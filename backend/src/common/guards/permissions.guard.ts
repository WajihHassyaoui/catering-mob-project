import { CanActivate, ExecutionContext, ForbiddenException, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { UserRole } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AuthenticatedUser } from '../types/authenticated-user';
import { MemberPermission, PERMISSIONS_KEY } from '../decorators/permissions.decorator';

/**
 * Enforces `@RequirePermissions(...)` for company members.
 *
 * Resolution order:
 *  - PLATTER_ADMIN  -> always allowed (platform operator).
 *  - COMPANY_ADMIN  -> always allowed for their own company.
 *  - CLIENT/employee -> must have an ACTIVE membership whose `permissions`
 *                       JSON grants every required flag.
 */
@Injectable()
export class PermissionsGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const required = this.reflector.getAllAndOverride<MemberPermission[]>(PERMISSIONS_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (!required || required.length === 0) return true;

    const { user } = context.switchToHttp().getRequest<{ user?: AuthenticatedUser }>();
    if (!user) throw new ForbiddenException('Authentication required');

    if (user.role === UserRole.PLATTER_ADMIN || user.role === UserRole.COMPANY_ADMIN) {
      return true;
    }

    if (!user.companyId) {
      throw new ForbiddenException('You are not a member of any company');
    }

    const membership = await this.prisma.companyMember.findUnique({
      where: { companyId_userId: { companyId: user.companyId, userId: user.id } },
      select: { status: true, permissions: true },
    });

    if (!membership || membership.status !== 'ACTIVE') {
      throw new ForbiddenException('Your company membership is not active');
    }

    const permissions = (membership.permissions ?? {}) as Record<string, boolean>;
    const missing = required.filter((flag) => permissions[flag] !== true);
    if (missing.length > 0) {
      throw new ForbiddenException(
        `Missing required permission(s): ${missing.join(', ')}`,
      );
    }
    return true;
  }
}
