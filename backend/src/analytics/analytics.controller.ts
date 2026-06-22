import { Controller, Get, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { CompanyApprovedGuard } from '../common/guards/company-approved.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { AnalyticsService } from './analytics.service';

@ApiTags('Company · Analytics')
@ApiBearerAuth()
@Controller('company')
@UseGuards(RolesGuard, CompanyApprovedGuard)
@Roles(UserRole.COMPANY_ADMIN)
export class CompanyAnalyticsController {
  constructor(private readonly analytics: AnalyticsService) {}

  @Get(['analytics', 'dashboard', 'reports'])
  @ApiOperation({ summary: 'Company spending analytics & dashboard' })
  company(@CurrentUser() user: AuthenticatedUser) {
    return this.analytics.companyAnalytics(user);
  }
}

@ApiTags('Admin · Analytics')
@ApiBearerAuth()
@Controller('admin')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminAnalyticsController {
  constructor(private readonly analytics: AnalyticsService) {}

  @Get(['analytics', 'dashboard', 'reports'])
  @ApiOperation({ summary: 'Platform-wide analytics & dashboard' })
  platform() {
    return this.analytics.adminAnalytics();
  }
}
