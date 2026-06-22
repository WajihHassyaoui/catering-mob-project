import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { CompanyStatus, OrderStatus, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit-logs/audit.service';
import { AppEvents, CompanyApprovalEvent } from '../common/events/app-events';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeCompany } from '../common/serializers/company.serializer';
import { toNumberOr } from '../common/utils/decimal.util';
import { generateCode } from '../common/utils/generators.util';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { apiToEnum } from '../common/utils/role.util';
import { AdminCompanyQueryDto, RejectCompanyDto, UpdateCompanyDto } from './dto/company.dto';

interface CompanyStat {
  memberCount: number;
  monthlySpend: number;
}

@Injectable()
export class CompaniesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly events: EventEmitter2,
  ) {}

  private startOfMonth(): Date {
    const now = new Date();
    return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1));
  }

  /** Aggregate member counts + current-month spend for a set of companies. */
  private async statsFor(companyIds: string[]): Promise<Map<string, CompanyStat>> {
    const map = new Map<string, CompanyStat>();
    if (companyIds.length === 0) return map;

    const [members, spend] = await Promise.all([
      this.prisma.companyMember.groupBy({
        by: ['companyId'],
        where: { companyId: { in: companyIds }, status: 'ACTIVE' },
        _count: { _all: true },
      }),
      this.prisma.order.groupBy({
        by: ['companyId'],
        where: {
          companyId: { in: companyIds },
          createdAt: { gte: this.startOfMonth() },
          status: { not: OrderStatus.CANCELLED },
        },
        _sum: { total: true },
      }),
    ]);

    for (const id of companyIds) map.set(id, { memberCount: 0, monthlySpend: 0 });
    for (const m of members) {
      map.get(m.companyId!)!.memberCount = m._count._all;
    }
    for (const s of spend) {
      map.get(s.companyId!)!.monthlySpend = toNumberOr(s._sum.total);
    }
    return map;
  }

  private async resolveCompanyId(user: AuthenticatedUser): Promise<string> {
    if (user.companyId) return user.companyId;
    const company = await this.prisma.company.findFirst({
      where: { adminUserId: user.id, deletedAt: null },
      select: { id: true },
    });
    if (!company) throw new NotFoundException('You are not associated with a company');
    return company.id;
  }

  async getMyCompany(user: AuthenticatedUser) {
    const companyId = await this.resolveCompanyId(user);
    const company = await this.prisma.company.findFirst({
      where: { id: companyId, deletedAt: null },
    });
    if (!company) throw new NotFoundException('Company not found');
    const stats = await this.statsFor([company.id]);
    return serializeCompany(company, stats.get(company.id));
  }

  async updateMyCompany(user: AuthenticatedUser, dto: UpdateCompanyDto) {
    const companyId = await this.resolveCompanyId(user);
    const company = await this.prisma.company.findFirst({
      where: { id: companyId, deletedAt: null },
      select: { adminUserId: true },
    });
    if (!company) throw new NotFoundException('Company not found');
    if (company.adminUserId !== user.id) {
      throw new ForbiddenException('Only the company administrator can update the company');
    }

    const updated = await this.prisma.company.update({
      where: { id: companyId },
      data: {
        name: dto.name,
        phone: dto.phone,
        website: dto.website,
        industry: dto.industry,
        size: dto.size,
        logoUrl: dto.logoUrl,
        description: dto.description,
        billingEmail: dto.billingEmail,
        taxId: dto.taxId,
        dailySpendingLimit: dto.dailySpendingLimit,
      },
    });

    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'UPDATE',
      entityType: 'Company',
      entityId: companyId,
      companyId,
      description: 'Company profile updated',
    });

    const stats = await this.statsFor([companyId]);
    return serializeCompany(updated, stats.get(companyId));
  }

  /** Rotate (or create) the shared employee invite code. */
  async generateInviteCode(user: AuthenticatedUser) {
    const companyId = await this.resolveCompanyId(user);
    const company = await this.prisma.company.findFirst({
      where: { id: companyId, deletedAt: null },
      select: { status: true, name: true },
    });
    if (!company) throw new NotFoundException('Company not found');
    if (company.status !== CompanyStatus.APPROVED) {
      throw new ForbiddenException('Invite codes are available once the company is approved');
    }

    const inviteCode = `${company.name.replace(/[^A-Za-z0-9]/g, '').slice(0, 6).toUpperCase()}-${generateCode(5)}`;
    await this.prisma.company.update({ where: { id: companyId }, data: { inviteCode } });

    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'GENERATE_INVITE_CODE',
      entityType: 'Company',
      entityId: companyId,
      companyId,
    });

    return { inviteCode };
  }

  // ── Admin ──────────────────────────────────────────────────────────────────

  async adminList(query: AdminCompanyQueryDto) {
    const { page, limit, skip, take } = resolvePagination(query);
    const where: Prisma.CompanyWhereInput = {
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as CompanyStatus } : {}),
      ...(query.search
        ? {
            OR: [
              { name: { contains: query.search, mode: 'insensitive' } },
              { email: { contains: query.search, mode: 'insensitive' } },
            ],
          }
        : {}),
    };

    const [companies, total] = await this.prisma.$transaction([
      this.prisma.company.findMany({ where, orderBy: { createdAt: 'desc' }, skip, take }),
      this.prisma.company.count({ where }),
    ]);

    const stats = await this.statsFor(companies.map((c) => c.id));
    return buildPaginatedResult(
      companies.map((c) => serializeCompany(c, stats.get(c.id))),
      total,
      page,
      limit,
    );
  }

  async adminGetOne(id: string) {
    const company = await this.prisma.company.findFirst({ where: { id, deletedAt: null } });
    if (!company) throw new NotFoundException('Company not found');
    const stats = await this.statsFor([id]);
    return serializeCompany(company, stats.get(id));
  }

  async approve(admin: AuthenticatedUser, id: string) {
    return this.transition(admin, id, CompanyStatus.APPROVED, {
      approvedAt: new Date(),
      approvedById: admin.id,
      rejectionReason: null,
      inviteCode:
        (await this.prisma.company.findUnique({ where: { id }, select: { inviteCode: true } }))
          ?.inviteCode ?? generateCode(8),
    });
  }

  async reject(admin: AuthenticatedUser, id: string, dto: RejectCompanyDto) {
    return this.transition(admin, id, CompanyStatus.REJECTED, {
      rejectionReason: dto.reason ?? 'Application rejected',
    });
  }

  async suspend(admin: AuthenticatedUser, id: string, dto: RejectCompanyDto) {
    return this.transition(admin, id, CompanyStatus.SUSPENDED, {
      rejectionReason: dto.reason ?? 'Account suspended',
    });
  }

  private async transition(
    admin: AuthenticatedUser,
    id: string,
    status: CompanyStatus,
    extra: Prisma.CompanyUncheckedUpdateInput,
  ) {
    const existing = await this.prisma.company.findFirst({
      where: { id, deletedAt: null },
      select: { id: true, adminUserId: true },
    });
    if (!existing) throw new NotFoundException('Company not found');

    const company = await this.prisma.company.update({
      where: { id },
      data: { status, ...extra },
    });

    await this.audit.log({
      actorId: admin.id,
      actorRole: admin.role,
      action: status,
      entityType: 'Company',
      entityId: id,
      companyId: id,
      description: `Company ${status.toLowerCase()} by platform admin`,
    });

    const stats = await this.statsFor([id]);
    const serialized = serializeCompany(company, stats.get(id));

    this.events.emit(AppEvents.COMPANY_APPROVAL_CHANGED, {
      companyId: id,
      adminUserId: existing.adminUserId,
      status: status.toLowerCase(),
      company: serialized,
    } satisfies CompanyApprovalEvent);

    return serialized;
  }
}
