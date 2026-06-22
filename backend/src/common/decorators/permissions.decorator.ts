import { SetMetadata } from '@nestjs/common';

/**
 * Company-member permission flags (mirror of the Flutter `MemberPermissions`
 * model — kept snake_case because they are persisted verbatim as a JSON blob).
 */
export type MemberPermission =
  | 'can_join_group_orders'
  | 'can_create_group_orders'
  | 'can_place_individual_orders'
  | 'can_request_catering'
  | 'can_approve_orders'
  | 'can_view_company_orders'
  | 'can_manage_billing'
  | 'is_company_admin';

export const PERMISSIONS_KEY = 'permissions';

/**
 * Requires the authenticated company member to hold the given permission(s).
 * Enforced by PermissionsGuard. PLATTER_ADMIN and the company's own
 * COMPANY_ADMIN implicitly satisfy every permission.
 */
export const RequirePermissions = (...permissions: MemberPermission[]) =>
  SetMetadata(PERMISSIONS_KEY, permissions);
