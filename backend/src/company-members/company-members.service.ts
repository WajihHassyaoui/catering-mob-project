import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { CompanyMemberStatus, CompanyStatus, Prisma, UserRole } from '@prisma/client';
import { randomBytes } from 'crypto';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit-logs/audit.service';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeCompanyMember } from '../common/serializers/user.serializer';
import { PaginationQueryDto } from '../common/dto/pagination-query.dto';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { hashPassword } from '../common/utils/password.util';
import { mergePermissions, pickKnownPermissions } from '../common/utils/permissions.util';
import { InviteMemberDto, UpdateMemberDto } from './dto/member.dto';

@Injectable()
export class CompanyMembersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
  ) {}

  private async resolveCompany(user: AuthenticatedUser) {
    const companyId =
      user.companyId ??
      (
        await this.prisma.company.findFirst({
          where: { adminUserId: user.id, deletedAt: null },
          select: { id: true },
        })
      )?.id;
    if (!companyId) throw new NotFoundException('You are not associated with a company');

    const company = await this.prisma.company.findFirst({
      where: { id: companyId, deletedAt: null },
      select: { id: true, status: true, adminUserId: true },
    });
    if (!company) throw new NotFoundException('Company not found');
    return company;
  }

  async list(user: AuthenticatedUser, query: PaginationQueryDto) {
    const company = await this.resolveCompany(user);
    const { page, limit, skip, take } = resolvePagination(query);
    const where: Prisma.CompanyMemberWhereInput = {
      companyId: company.id,
      ...(query.search
        ? {
            user: {
              OR: [
                { fullName: { contains: query.search, mode: 'insensitive' } },
                { email: { contains: query.search, mode: 'insensitive' } },
              ],
            },
          }
        : {}),
    };

    const [members, total] = await this.prisma.$transaction([
      this.prisma.companyMember.findMany({
        where,
        include: { user: true },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.companyMember.count({ where }),
    ]);

    return buildPaginatedResult(members.map(serializeCompanyMember), total, page, limit);
  }

  async invite(user: AuthenticatedUser, dto: InviteMemberDto) {
    const company = await this.resolveCompany(user);
    if (company.status !== CompanyStatus.APPROVED) {
      throw new ForbiddenException('Your company must be approved before inviting members');
    }

    const email = dto.email.toLowerCase().trim();
    let target = await this.prisma.user.findUnique({ where: { email } });

    if (!target) {
      // Create a stub account the invitee can claim via forgot-password.
      target = await this.prisma.user.create({
        data: {
          email,
          passwordHash: await hashPassword(randomBytes(24).toString('hex'), 10),
          fullName: dto.fullName?.trim() || email.split('@')[0],
          role: UserRole.CLIENT,
          companyId: company.id,
        },
      });
    } else {
      if (target.companyId && target.companyId !== company.id) {
        throw new ConflictException('This user already belongs to another company');
      }
      if (!target.companyId) {
        await this.prisma.user.update({ where: { id: target.id }, data: { companyId: company.id } });
      }
    }

    const member = await this.prisma.companyMember.upsert({
      where: { companyId_userId: { companyId: company.id, userId: target.id } },
      create: {
        companyId: company.id,
        userId: target.id,
        department: dto.department,
        roleInCompany: dto.roleInCompany ?? 'Employee',
        status: CompanyMemberStatus.ACTIVE,
        spendingLimit: dto.spendingLimit,
        permissions: mergePermissions(dto.permissions) as unknown as Prisma.InputJsonValue,
      },
      update: {
        department: dto.department,
        roleInCompany: dto.roleInCompany,
        status: CompanyMemberStatus.ACTIVE,
        spendingLimit: dto.spendingLimit,
      },
      include: { user: true },
    });

    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'INVITE_MEMBER',
      entityType: 'CompanyMember',
      entityId: member.id,
      companyId: company.id,
      description: `Invited ${email}`,
    });

    return serializeCompanyMember(member);
  }

  async update(user: AuthenticatedUser, memberId: string, dto: UpdateMemberDto) {
    const company = await this.resolveCompany(user);
    const member = await this.prisma.companyMember.findFirst({
      where: { id: memberId, companyId: company.id },
      include: { user: true },
    });
    if (!member) throw new NotFoundException('Member not found');

    let permissions: Prisma.InputJsonValue | undefined;
    if (dto.permissions) {
      const existing = (member.permissions ?? {}) as Record<string, boolean>;
      permissions = { ...existing, ...pickKnownPermissions(dto.permissions) } as Prisma.InputJsonValue;
    }

    const updated = await this.prisma.companyMember.update({
      where: { id: memberId },
      data: {
        department: dto.department,
        roleInCompany: dto.roleInCompany,
        spendingLimit: dto.spendingLimit,
        status: dto.status
          ? (dto.status.toUpperCase() as CompanyMemberStatus)
          : undefined,
        permissions,
      },
      include: { user: true },
    });

    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'UPDATE_MEMBER',
      entityType: 'CompanyMember',
      entityId: memberId,
      companyId: company.id,
    });

    return serializeCompanyMember(updated);
  }

  async remove(user: AuthenticatedUser, memberId: string) {
    const company = await this.resolveCompany(user);
    const member = await this.prisma.companyMember.findFirst({
      where: { id: memberId, companyId: company.id },
      select: { id: true, userId: true },
    });
    if (!member) throw new NotFoundException('Member not found');
    if (member.userId === company.adminUserId) {
      throw new BadRequestException('The company administrator cannot be removed');
    }

    await this.prisma.$transaction([
      this.prisma.companyMember.delete({ where: { id: memberId } }),
      this.prisma.user.updateMany({
        where: { id: member.userId, companyId: company.id },
        data: { companyId: null },
      }),
    ]);

    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'REMOVE_MEMBER',
      entityType: 'CompanyMember',
      entityId: memberId,
      companyId: company.id,
    });

    return { message: 'Member removed' };
  }
}
