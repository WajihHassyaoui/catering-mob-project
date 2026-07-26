import { Body, Controller, Delete, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { CompanyApprovedGuard } from '../common/guards/company-approved.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { CateringService } from './catering.service';
import {
  CateringQueryDto,
  CreateCateringPackageDto,
  CreateCateringRequestDto,
  CreateQuoteDto,
  JoinCateringRequestDto,
  UpdateCateringPackageDto,
  UpdateCateringStatusDto,
} from './dto/catering.dto';

@ApiTags('Catering')
@ApiBearerAuth()
@Controller('catering')
export class CateringController {
  constructor(private readonly catering: CateringService) {}

  @Get('packages')
  @ApiOperation({ summary: 'Browse available catering packages' })
  packages() {
    return this.catering.listPackages();
  }
}

/** Client-facing catering requests. */
@ApiTags('Catering · Requests')
@ApiBearerAuth()
@Controller('catering-requests')
export class CateringRequestsController {
  constructor(private readonly catering: CateringService) {}

  @Post()
  @ApiOperation({ summary: 'Submit a catering request' })
  create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateCateringRequestDto) {
    return this.catering.createRequest(user, dto);
  }

  @Post('join')
  @ApiOperation({ summary: 'Join an event request using its join code' })
  join(@CurrentUser() user: AuthenticatedUser, @Body() dto: JoinCateringRequestDto) {
    return this.catering.joinRequest(user, dto);
  }

  @Get('my')
  @ApiOperation({ summary: 'List my catering requests' })
  listMine(@CurrentUser() user: AuthenticatedUser, @Query() query: CateringQueryDto) {
    return this.catering.listMine(user, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a catering request' })
  getOne(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.catering.getOne(user, id);
  }

  @Patch(':id/accept-quote')
  @ApiOperation({ summary: 'Accept the quote for a catering request' })
  accept(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.catering.acceptQuote(user, id);
  }

  @Patch(':id/reject-quote')
  @ApiOperation({ summary: 'Reject the quote for a catering request' })
  reject(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.catering.rejectQuote(user, id);
  }
}

/** Company portal catering requests. */
@ApiTags('Company · Catering')
@ApiBearerAuth()
@Controller('company/catering-requests')
@UseGuards(RolesGuard, CompanyApprovedGuard)
@Roles(UserRole.COMPANY_ADMIN)
export class CompanyCateringController {
  constructor(private readonly catering: CateringService) {}

  @Post()
  @ApiOperation({ summary: 'Submit a corporate catering request' })
  create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateCateringRequestDto) {
    return this.catering.createRequest(user, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List my company catering requests' })
  list(@CurrentUser() user: AuthenticatedUser, @Query() query: CateringQueryDto) {
    return this.catering.listForCompany(user, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a company catering request' })
  getOne(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.catering.getOne(user, id);
  }

  @Patch(':id/accept-quote')
  @ApiOperation({ summary: 'Accept a catering quote (generates an invoice)' })
  accept(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.catering.acceptQuote(user, id);
  }

  @Patch(':id/reject-quote')
  @ApiOperation({ summary: 'Reject a catering quote' })
  reject(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.catering.rejectQuote(user, id);
  }
}

/** Platform admin catering operations. */
@ApiTags('Admin · Catering')
@ApiBearerAuth()
@Controller('admin/catering-requests')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminCateringController {
  constructor(private readonly catering: CateringService) {}

  @Get()
  @ApiOperation({ summary: 'List all catering requests' })
  list(@Query() query: CateringQueryDto) {
    return this.catering.adminList(query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get any catering request' })
  getOne(@CurrentUser() admin: AuthenticatedUser, @Param('id') id: string) {
    return this.catering.getOne(admin, id);
  }

  @Post(':id/quote')
  @ApiOperation({ summary: 'Send a quote for a catering request' })
  quote(@Param('id') id: string, @CurrentUser() admin: AuthenticatedUser, @Body() dto: CreateQuoteDto) {
    return this.catering.createQuote(admin, id, dto);
  }

  @Patch(':id/status')
  @ApiOperation({ summary: 'Update catering request status (accept/reject/complete/cancel)' })
  updateStatus(
    @Param('id') id: string,
    @CurrentUser() admin: AuthenticatedUser,
    @Body() dto: UpdateCateringStatusDto,
  ) {
    return this.catering.adminUpdateStatus(admin, id, dto);
  }
}

/** Platform admin catering package catalog management. */
@ApiTags('Admin · Catering Packages')
@ApiBearerAuth()
@Controller('admin/catering-packages')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminCateringPackagesController {
  constructor(private readonly catering: CateringService) {}

  @Get()
  @ApiOperation({ summary: 'List all catering packages' })
  list() {
    return this.catering.adminListPackages();
  }

  @Post()
  @ApiOperation({ summary: 'Create a catering package' })
  create(@Body() dto: CreateCateringPackageDto) {
    return this.catering.createPackage(dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a catering package' })
  update(@Param('id') id: string, @Body() dto: UpdateCateringPackageDto) {
    return this.catering.updatePackage(id, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Remove a catering package' })
  remove(@Param('id') id: string) {
    return this.catering.removePackage(id);
  }
}
