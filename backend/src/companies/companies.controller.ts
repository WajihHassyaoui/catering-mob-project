import { Body, Controller, Get, Param, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { CompaniesService } from './companies.service';
import { AdminCompanyQueryDto, RejectCompanyDto, UpdateCompanyDto } from './dto/company.dto';
import { Query } from '@nestjs/common';

/** Company self-service (the authenticated company administrator). */
@ApiTags('Company')
@ApiBearerAuth()
@Controller()
@UseGuards(RolesGuard)
@Roles(UserRole.COMPANY_ADMIN)
export class CompaniesController {
  constructor(private readonly companies: CompaniesService) {}

  @Get(['company/profile', 'companies/me'])
  @ApiOperation({ summary: 'Get my company profile + stats' })
  getMine(@CurrentUser() user: AuthenticatedUser) {
    return this.companies.getMyCompany(user);
  }

  @Patch(['company/profile', 'companies/me'])
  @ApiOperation({ summary: 'Update my company profile' })
  updateMine(@CurrentUser() user: AuthenticatedUser, @Body() dto: UpdateCompanyDto) {
    return this.companies.updateMyCompany(user, dto);
  }

  @Post('company/invite-code')
  @ApiOperation({ summary: 'Generate / rotate the shared employee invite code' })
  generateInviteCode(@CurrentUser() user: AuthenticatedUser) {
    return this.companies.generateInviteCode(user);
  }
}

/** Platform administration of companies (approval workflow). */
@ApiTags('Admin · Companies')
@ApiBearerAuth()
@Controller('admin/companies')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminCompaniesController {
  constructor(private readonly companies: CompaniesService) {}

  @Get()
  @ApiOperation({ summary: 'List companies (filter by status / search)' })
  list(@Query() query: AdminCompanyQueryDto) {
    return this.companies.adminList(query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a company by id' })
  getOne(@Param('id') id: string) {
    return this.companies.adminGetOne(id);
  }

  @Patch(':id/approve')
  @ApiOperation({ summary: 'Approve a pending company' })
  approve(@CurrentUser() admin: AuthenticatedUser, @Param('id') id: string) {
    return this.companies.approve(admin, id);
  }

  @Patch(':id/reject')
  @ApiOperation({ summary: 'Reject a company application' })
  reject(
    @CurrentUser() admin: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: RejectCompanyDto,
  ) {
    return this.companies.reject(admin, id, dto);
  }

  @Patch(':id/suspend')
  @ApiOperation({ summary: 'Suspend an approved company' })
  suspend(
    @CurrentUser() admin: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: RejectCompanyDto,
  ) {
    return this.companies.suspend(admin, id, dto);
  }
}
