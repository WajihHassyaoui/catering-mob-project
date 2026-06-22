import { Address, CompanyMember, Prisma, User } from '@prisma/client';
import { toApiRole } from '../utils/role.util';
import { toNumber } from '../utils/decimal.util';

/** Serialize a User to the public API shape (snake_cased by the interceptor). */
export function serializeUser(user: User) {
  return {
    id: user.id,
    email: user.email,
    fullName: user.fullName,
    phone: user.phone ?? '',
    role: toApiRole(user.role),
    avatarUrl: user.avatarUrl ?? null,
    companyId: user.companyId ?? null,
    isEmailVerified: user.isEmailVerified,
    dietaryPreferences: user.dietaryPreferences ?? [],
    allergyTags: user.allergyTags ?? [],
    createdAt: user.createdAt,
  };
}

export function serializeAddress(address: Address) {
  return {
    id: address.id,
    label: address.label,
    street: address.street,
    city: address.city,
    state: address.state,
    zip: address.zip,
    country: address.country,
    isDefault: address.isDefault,
    latitude: address.latitude,
    longitude: address.longitude,
  };
}

type CompanyMemberWithUser = Prisma.CompanyMemberGetPayload<{ include: { user: true } }>;

export function serializeCompanyMember(member: CompanyMemberWithUser) {
  return {
    id: member.id,
    userId: member.userId,
    companyId: member.companyId,
    fullName: member.user.fullName,
    email: member.user.email,
    phone: member.user.phone ?? '',
    department: member.department ?? '',
    roleInCompany: member.roleInCompany,
    spendingLimit: toNumber(member.spendingLimit),
    permissions: member.permissions ?? {},
    status: member.status.toLowerCase(),
    joinedAt: member.joinedAt,
  };
}
