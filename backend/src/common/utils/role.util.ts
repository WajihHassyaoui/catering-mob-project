import { UserRole } from '@prisma/client';

/** Role strings as the Flutter client expects them on the wire. */
export type ApiRole = 'client' | 'company' | 'admin';

const ROLE_TO_API: Record<UserRole, ApiRole> = {
  CLIENT: 'client',
  COMPANY_ADMIN: 'company',
  PLATTER_ADMIN: 'admin',
};

const API_TO_ROLE: Record<string, UserRole> = {
  client: UserRole.CLIENT,
  company: UserRole.COMPANY_ADMIN,
  admin: UserRole.PLATTER_ADMIN,
  // also accept the canonical enum names
  CLIENT: UserRole.CLIENT,
  COMPANY_ADMIN: UserRole.COMPANY_ADMIN,
  PLATTER_ADMIN: UserRole.PLATTER_ADMIN,
};

export const toApiRole = (role: UserRole): ApiRole => ROLE_TO_API[role];

export const fromApiRole = (value: string): UserRole | undefined =>
  API_TO_ROLE[value?.trim()];

/** Lowercase an enum value for the wire (e.g. OUT_FOR_DELIVERY -> out_for_delivery). */
export const enumToApi = (value: string | null | undefined): string | null =>
  value ? value.toLowerCase() : null;

/** Uppercase a wire value back to an enum member (e.g. out_for_delivery -> OUT_FOR_DELIVERY). */
export const apiToEnum = (value: string): string => value?.trim().toUpperCase();
