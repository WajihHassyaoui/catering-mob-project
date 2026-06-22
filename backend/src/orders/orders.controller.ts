import { Body, Controller, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { CompanyApprovedGuard } from '../common/guards/company-approved.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { OrdersService } from './orders.service';
import { CreateOrderDto, OrderQueryDto, UpdateOrderStatusDto } from './dto/order.dto';

@ApiTags('Orders')
@ApiBearerAuth()
@Controller('orders')
export class OrdersController {
  constructor(private readonly orders: OrdersService) {}

  @Post()
  @ApiOperation({ summary: 'Place an individual meal order' })
  create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateOrderDto) {
    return this.orders.create(user, dto);
  }

  @Get('my')
  @ApiOperation({ summary: 'List my orders' })
  listMine(@CurrentUser() user: AuthenticatedUser, @Query() query: OrderQueryDto) {
    return this.orders.listMine(user, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get one of my orders (with status history)' })
  getOne(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.orders.getOne(user, id);
  }

  @Post(':id/cancel')
  @ApiOperation({ summary: 'Cancel a pending/confirmed order' })
  cancel(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.orders.cancel(user, id);
  }
}

@ApiTags('Company · Orders')
@ApiBearerAuth()
@Controller('company/orders')
@UseGuards(RolesGuard, CompanyApprovedGuard)
@Roles(UserRole.COMPANY_ADMIN)
export class CompanyOrdersController {
  constructor(private readonly orders: OrdersService) {}

  @Get()
  @ApiOperation({ summary: 'List all orders placed under my company' })
  list(@CurrentUser() user: AuthenticatedUser, @Query() query: OrderQueryDto) {
    return this.orders.listForCompany(user, query);
  }
}

@ApiTags('Admin · Orders')
@ApiBearerAuth()
@Controller('admin/orders')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminOrdersController {
  constructor(private readonly orders: OrdersService) {}

  @Get()
  @ApiOperation({ summary: 'List all platform orders' })
  list(@Query() query: OrderQueryDto) {
    return this.orders.adminList(query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get any order' })
  getOne(@CurrentUser() admin: AuthenticatedUser, @Param('id') id: string) {
    return this.orders.getOne(admin, id);
  }

  @Patch(':id/status')
  @ApiOperation({ summary: 'Update an order status (dispatch workflow)' })
  updateStatus(
    @CurrentUser() admin: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: UpdateOrderStatusDto,
  ) {
    return this.orders.adminUpdateStatus(admin, id, dto);
  }
}
