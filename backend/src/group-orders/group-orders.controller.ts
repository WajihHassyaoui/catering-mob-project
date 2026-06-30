import { Body, Controller, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { CompanyApprovedGuard } from '../common/guards/company-approved.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { GroupOrdersService } from './group-orders.service';
import {
  CreateGroupOrderDto,
  GroupOrderQueryDto,
  JoinGroupOrderDto,
  SubmitGroupOrderItemsDto,
  UpdateGroupOrderStatusDto,
} from './dto/group-order.dto';

@ApiTags('Group Orders')
@ApiBearerAuth()
@Controller('group-orders')
export class GroupOrdersController {
  constructor(private readonly groupOrders: GroupOrdersService) {}

  @Get('my')
  @ApiOperation({ summary: 'List group orders I created or joined' })
  listMine(@CurrentUser() user: AuthenticatedUser, @Query() query: GroupOrderQueryDto) {
    return this.groupOrders.listMine(user, query);
  }

  @Post('join')
  @ApiOperation({ summary: 'Join a group order using its invitation code' })
  join(@CurrentUser() user: AuthenticatedUser, @Body() dto: JoinGroupOrderDto) {
    return this.groupOrders.join(user, dto);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a group order with participants & selections' })
  getOne(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.groupOrders.getOne(user, id);
  }

  @Post(':id/items')
  @ApiOperation({ summary: 'Submit / replace my meal selections in a group order' })
  submitItems(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: SubmitGroupOrderItemsDto,
  ) {
    return this.groupOrders.submitItems(user, id, dto);
  }
}

@ApiTags('Company · Group Orders')
@ApiBearerAuth()
@Controller('company/group-orders')
@UseGuards(RolesGuard, CompanyApprovedGuard)
@Roles(UserRole.COMPANY_ADMIN, UserRole.CLIENT)
export class CompanyGroupOrdersController {
  constructor(private readonly groupOrders: GroupOrdersService) {}

  @Post()
  @ApiOperation({ summary: 'Create a company group lunch order' })
  create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateGroupOrderDto) {
    return this.groupOrders.createForCompany(user, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List my company group orders' })
  list(@CurrentUser() user: AuthenticatedUser, @Query() query: GroupOrderQueryDto) {
    return this.groupOrders.listForCompany(user, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a company group order' })
  getOne(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.groupOrders.getOne(user, id);
  }

  @Patch([':id/close', ':id/review'])
  @ApiOperation({ summary: 'Close a group order for further submissions' })
  close(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.groupOrders.close(user, id);
  }
}

@ApiTags('Admin · Group Orders')
@ApiBearerAuth()
@Controller('admin/group-orders')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminGroupOrdersController {
  constructor(private readonly groupOrders: GroupOrdersService) {}

  @Get()
  @ApiOperation({ summary: 'List all group orders' })
  list(@Query() query: GroupOrderQueryDto) {
    return this.groupOrders.adminList(query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get any group order' })
  getOne(@CurrentUser() admin: AuthenticatedUser, @Param('id') id: string) {
    return this.groupOrders.getOne(admin, id);
  }

  @Patch(':id/status')
  @ApiOperation({ summary: 'Update a group order status' })
  updateStatus(
    @CurrentUser() admin: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: UpdateGroupOrderStatusDto,
  ) {
    return this.groupOrders.adminUpdateStatus(admin, id, dto);
  }
}
