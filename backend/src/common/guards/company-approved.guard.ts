import { CanActivate, ExecutionContext, ForbiddenException, Injectable } from '@nestjs/common';
import { CompanyStatus, UserRole } from '@prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { AuthenticatedUser } from '../types/authenticated-user';

/**
 * Gates company-only features behind an APPROVED company.
 * PLATTER_ADMIN bypasses this check. Company admins / employees must belong to
 * a company whose status is APPROVED (PENDING/REJECTED/SUSPENDED are blocked).
 */
@Injectable()
export class CompanyApprovedGuard implements CanActivate {
  constructor(private readonly prisma: PrismaService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const { user } = context.switchToHttp().getRequest<{ user?: AuthenticatedUser }>();
    if (!user) throw new ForbiddenException('Authentication required');

    if (user.role === UserRole.PLATTER_ADMIN) return true;

    if (!user.companyId) {
      throw new ForbiddenException('You are not associated with a company');
    }

    const company = await this.prisma.company.findFirst({
      where: { id: user.companyId, deletedAt: null },
      select: { status: true },
    });

    if (!company) throw new ForbiddenException('Company not found');

    if (company.status !== CompanyStatus.APPROVED) {
      throw new ForbiddenException(
        `Company features are locked until your company is approved (current status: ${company.status.toLowerCase()})`,
      );
    }
    return true;
  }
}
