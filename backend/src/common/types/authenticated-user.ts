import { UserRole } from '@prisma/client';

/** Shape attached to `request.user` after JWT validation. */
export interface AuthenticatedUser {
  id: string;
  email: string;
  role: UserRole;
  companyId: string | null;
  fullName: string;
}

/** Decoded access-token payload. */
export interface JwtPayload {
  sub: string;
  email: string;
  role: UserRole;
  companyId: string | null;
  type: 'access';
  iat?: number;
  exp?: number;
}

/** Decoded refresh-token payload. */
export interface RefreshTokenPayload {
  sub: string;
  jti: string;
  family: string;
  type: 'refresh';
  iat?: number;
  exp?: number;
}
