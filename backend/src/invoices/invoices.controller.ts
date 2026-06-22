import { Body, Controller, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { CompanyApprovedGuard } from '../common/guards/company-approved.guard';
import { RequirePermissions } from '../common/decorators/permissions.decorator';
import { PermissionsGuard } from '../common/guards/permissions.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { InvoicesService } from './invoices.service';
import { CreateInvoiceDto, InvoiceQueryDto, UpdateInvoiceStatusDto } from './dto/invoice.dto';

@ApiTags('Company · Invoices')
@ApiBearerAuth()
@Controller('company/invoices')
@UseGuards(RolesGuard, CompanyApprovedGuard, PermissionsGuard)
@Roles(UserRole.COMPANY_ADMIN, UserRole.CLIENT)
@RequirePermissions('can_manage_billing')
export class CompanyInvoicesController {
  constructor(private readonly invoices: InvoicesService) {}

  @Get()
  @ApiOperation({ summary: 'List my company invoices' })
  list(@CurrentUser() user: AuthenticatedUser, @Query() query: InvoiceQueryDto) {
    return this.invoices.listForCompany(user, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a company invoice' })
  getOne(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.invoices.getOne(user, id);
  }
}

@ApiTags('Admin · Invoices')
@ApiBearerAuth()
@Controller('admin/invoices')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminInvoicesController {
  constructor(private readonly invoices: InvoicesService) {}

  @Get()
  @ApiOperation({ summary: 'List all invoices' })
  list(@Query() query: InvoiceQueryDto) {
    return this.invoices.adminList(query);
  }

  @Post()
  @ApiOperation({ summary: 'Issue a new invoice' })
  create(@CurrentUser() admin: AuthenticatedUser, @Body() dto: CreateInvoiceDto) {
    return this.invoices.adminCreate(admin, dto);
  }

  @Patch(':id/status')
  @ApiOperation({ summary: 'Update invoice status (mark paid/overdue/cancelled)' })
  updateStatus(
    @CurrentUser() admin: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: UpdateInvoiceStatusDto,
  ) {
    return this.invoices.adminUpdateStatus(admin, id, dto);
  }
}
