import { Global, Module } from '@nestjs/common';
import { CompanyApprovedGuard } from './guards/company-approved.guard';
import { PermissionsGuard } from './guards/permissions.guard';
import { RolesGuard } from './guards/roles.guard';

/**
 * Global module exposing the reusable DI-dependent guards so any feature module
 * can `@UseGuards(CompanyApprovedGuard, PermissionsGuard)` without re-providing
 * them. (JwtAuthGuard + RolesGuard are bound globally via APP_GUARD in AppModule.)
 */
@Global()
@Module({
  providers: [RolesGuard, PermissionsGuard, CompanyApprovedGuard],
  exports: [RolesGuard, PermissionsGuard, CompanyApprovedGuard],
})
export class CommonModule {}
