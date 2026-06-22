import { Company } from '@prisma/client';
import { toNumber, toNumberOr } from '../utils/decimal.util';

export interface CompanyStats {
  memberCount?: number;
  monthlySpend?: number;
}

export function serializeCompany(company: Company, stats: CompanyStats = {}) {
  return {
    id: company.id,
    name: company.name,
    email: company.email,
    phone: company.phone ?? '',
    website: company.website ?? '',
    industry: company.industry ?? '',
    size: company.size ?? '',
    status: company.status.toLowerCase(),
    logoUrl: company.logoUrl ?? null,
    description: company.description ?? null,
    adminUserId: company.adminUserId,
    billingEmail: company.billingEmail,
    taxId: company.taxId ?? null,
    dailySpendingLimit: toNumber(company.dailySpendingLimit),
    createdAt: company.createdAt,
    approvedAt: company.approvedAt,
    rejectionReason: company.rejectionReason ?? null,
    memberCount: stats.memberCount ?? 0,
    monthlySpend: toNumberOr(stats.monthlySpend, 0),
  };
}
