import { ForbiddenException, Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  CateringRequestStatus,
  CompanyStatus,
  GroupOrderStatus,
  InvoiceStatus,
  OrderStatus,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { RedisService } from '../redis/redis.service';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeOrder } from '../common/serializers/order.serializer';
import { toNumberOr } from '../common/utils/decimal.util';

const RECENT_ORDER_INCLUDE = {
  items: true,
  company: { select: { name: true } },
  statusLogs: true,
};

@Injectable()
export class AnalyticsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly config: ConfigService,
  ) {}

  private get ttl(): number {
    return this.config.get<number>('cache.analyticsTtl', 300);
  }

  private startOfMonth(): Date {
    const now = new Date();
    return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1));
  }

  private countsByStatus(groups: { status: string; _count: { _all: number } }[]): Record<string, number> {
    return groups.reduce<Record<string, number>>((acc, g) => {
      acc[g.status.toLowerCase()] = g._count._all;
      return acc;
    }, {});
  }

  async companyAnalytics(user: AuthenticatedUser) {
    if (!user.companyId) throw new ForbiddenException('You are not associated with a company');
    const companyId = user.companyId;

    return this.redis.cacheAside(`analytics:company:${companyId}`, this.ttl, async () => {
      const [totalOrders, spend, monthSpend, activeMembers, pendingInvoices, statusGroups, recent] =
        await Promise.all([
          this.prisma.order.count({ where: { companyId, deletedAt: null } }),
          this.prisma.order.aggregate({
            where: { companyId, status: { not: OrderStatus.CANCELLED }, deletedAt: null },
            _sum: { total: true },
          }),
          this.prisma.order.aggregate({
            where: {
              companyId,
              status: { not: OrderStatus.CANCELLED },
              createdAt: { gte: this.startOfMonth() },
              deletedAt: null,
            },
            _sum: { total: true },
          }),
          this.prisma.companyMember.count({ where: { companyId, status: 'ACTIVE' } }),
          this.prisma.invoice.aggregate({
            where: { companyId, status: InvoiceStatus.PENDING, deletedAt: null },
            _sum: { total: true },
            _count: { _all: true },
          }),
          this.prisma.order.groupBy({
            by: ['status'],
            where: { companyId, deletedAt: null },
            _count: { _all: true },
          }),
          this.prisma.order.findMany({
            where: { companyId, deletedAt: null },
            include: RECENT_ORDER_INCLUDE,
            orderBy: { createdAt: 'desc' },
            take: 5,
          }),
        ]);

      return {
        totalOrders,
        totalSpend: toNumberOr(spend._sum.total),
        monthlySpend: toNumberOr(monthSpend._sum.total),
        activeMembers,
        pendingInvoices: {
          count: pendingInvoices._count._all,
          amount: toNumberOr(pendingInvoices._sum.total),
        },
        ordersByStatus: this.countsByStatus(statusGroups),
        recentOrders: recent.map(serializeOrder),
      };
    });
  }

  async adminAnalytics() {
    return this.redis.cacheAside('analytics:admin', this.ttl, async () => {
      const [
        totalCompanies,
        pendingCompanies,
        approvedCompanies,
        totalUsers,
        totalClients,
        totalOrders,
        revenue,
        activeGroupOrders,
        pendingCatering,
        statusGroups,
        recentOrders,
      ] = await Promise.all([
        this.prisma.company.count({ where: { deletedAt: null } }),
        this.prisma.company.count({ where: { status: CompanyStatus.PENDING, deletedAt: null } }),
        this.prisma.company.count({ where: { status: CompanyStatus.APPROVED, deletedAt: null } }),
        this.prisma.user.count({ where: { deletedAt: null } }),
        this.prisma.user.count({ where: { role: 'CLIENT', deletedAt: null } }),
        this.prisma.order.count({ where: { deletedAt: null } }),
        this.prisma.invoice.aggregate({
          where: { status: InvoiceStatus.PAID, deletedAt: null },
          _sum: { total: true },
        }),
        this.prisma.groupOrder.count({ where: { status: GroupOrderStatus.OPEN, deletedAt: null } }),
        this.prisma.cateringRequest.count({
          where: { status: CateringRequestStatus.PENDING, deletedAt: null },
        }),
        this.prisma.order.groupBy({
          by: ['status'],
          where: { deletedAt: null },
          _count: { _all: true },
        }),
        this.prisma.order.findMany({
          where: { deletedAt: null },
          include: RECENT_ORDER_INCLUDE,
          orderBy: { createdAt: 'desc' },
          take: 8,
        }),
      ]);

      return {
        totalCompanies,
        pendingCompanies,
        approvedCompanies,
        totalUsers,
        totalClients,
        totalOrders,
        totalRevenue: toNumberOr(revenue._sum.total),
        activeGroupOrders,
        pendingCateringRequests: pendingCatering,
        ordersByStatus: this.countsByStatus(statusGroups),
        recentOrders: recentOrders.map(serializeOrder),
      };
    });
  }
}
