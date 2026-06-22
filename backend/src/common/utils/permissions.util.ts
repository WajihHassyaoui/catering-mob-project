/**
 * Company-member permission map (persisted verbatim as JSON, snake_case to match
 * the Flutter `MemberPermissions` model).
 */
export interface MemberPermissions {
  can_join_group_orders: boolean;
  can_create_group_orders: boolean;
  can_place_individual_orders: boolean;
  can_request_catering: boolean;
  can_approve_orders: boolean;
  can_view_company_orders: boolean;
  can_manage_billing: boolean;
  is_company_admin: boolean;
}

/** Sensible defaults for a regular employee. */
export function defaultMemberPermissions(): MemberPermissions {
  return {
    can_join_group_orders: true,
    can_create_group_orders: false,
    can_place_individual_orders: true,
    can_request_catering: false,
    can_approve_orders: false,
    can_view_company_orders: false,
    can_manage_billing: false,
    is_company_admin: false,
  };
}

/** Full permissions for the company administrator. */
export function companyAdminPermissions(): MemberPermissions {
  return {
    can_join_group_orders: true,
    can_create_group_orders: true,
    can_place_individual_orders: true,
    can_request_catering: true,
    can_approve_orders: true,
    can_view_company_orders: true,
    can_manage_billing: true,
    is_company_admin: true,
  };
}

/** Merge partial overrides onto the employee defaults. */
export function mergePermissions(overrides?: Partial<MemberPermissions>): MemberPermissions {
  return { ...defaultMemberPermissions(), ...pickKnownPermissions(overrides) };
}

export const PERMISSION_KEYS: (keyof MemberPermissions)[] = [
  'can_join_group_orders',
  'can_create_group_orders',
  'can_place_individual_orders',
  'can_request_catering',
  'can_approve_orders',
  'can_view_company_orders',
  'can_manage_billing',
  'is_company_admin',
];

/** Keep only recognised boolean permission keys from an untrusted object. */
export function pickKnownPermissions(
  provided?: Record<string, unknown> | null,
): Partial<MemberPermissions> {
  const out: Partial<MemberPermissions> = {};
  if (!provided) return out;
  for (const key of PERMISSION_KEYS) {
    if (typeof provided[key] === 'boolean') out[key] = provided[key] as boolean;
  }
  return out;
}
