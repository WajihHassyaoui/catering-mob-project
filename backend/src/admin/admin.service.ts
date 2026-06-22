import { Injectable, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit-logs/audit.service';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeUser } from '../common/serializers/user.serializer';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { fromApiRole } from '../common/utils/role.util';
import { AdminUserQueryDto, UpdateUserStatusDto } from './dto/admin.dto';

@Injectable()
export class AdminService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly audit: AuditService,
    private readonly config: ConfigService,
  ) {}

  async listUsers(query: AdminUserQueryDto) {
    const { page, limit, skip, take } = resolvePagination(query);
    const where: Prisma.UserWhereInput = {
      deletedAt: null,
      ...(query.role ? { role: fromApiRole(query.role) } : {}),
      ...(query.search
        ? {
            OR: [
              { fullName: { contains: query.search, mode: 'insensitive' } },
              { email: { contains: query.search, mode: 'insensitive' } },
            ],
          }
        : {}),
    };

    const [users, total] = await this.prisma.$transaction([
      this.prisma.user.findMany({ where, orderBy: { createdAt: 'desc' }, skip, take }),
      this.prisma.user.count({ where }),
    ]);

    return buildPaginatedResult(users.map(serializeUser), total, page, limit);
  }

  async getUser(id: string) {
    const user = await this.prisma.user.findFirst({
      where: { id, deletedAt: null },
      include: { company: { select: { id: true, name: true, status: true } } },
    });
    if (!user) throw new NotFoundException('User not found');
    return {
      ...serializeUser(user),
      company: user.company
        ? { id: user.company.id, name: user.company.name, status: user.company.status.toLowerCase() }
        : null,
    };
  }

  async updateUserStatus(admin: AuthenticatedUser, id: string, dto: UpdateUserStatusDto) {
    const exists = await this.prisma.user.findFirst({
      where: { id, deletedAt: null },
      select: { id: true },
    });
    if (!exists) throw new NotFoundException('User not found');

    const user = await this.prisma.user.update({
      where: { id },
      data: { isActive: dto.isActive },
    });

    await this.audit.log({
      actorId: admin.id,
      actorRole: admin.role,
      action: dto.isActive ? 'ACTIVATE_USER' : 'DEACTIVATE_USER',
      entityType: 'User',
      entityId: id,
    });

    return serializeUser(user);
  }

  /** Platform settings surfaced from validated configuration (read-only). */
  getSettings() {
    return {
      currency: this.config.get<string>('payment.currency', 'USD'),
      taxRate: this.config.get<number>('business.taxRate', 0.08),
      deliveryFee: this.config.get<number>('business.deliveryFee', 4.99),
      invoiceDueDays: this.config.get<number>('business.invoiceDueDays', 15),
    };
  }
}
