import { Module } from '@nestjs/common';
import {
  AdminOrdersController,
  CompanyOrdersController,
  OrdersController,
} from './orders.controller';
import { OrdersService } from './orders.service';

@Module({
  controllers: [OrdersController, CompanyOrdersController, AdminOrdersController],
  providers: [OrdersService],
  exports: [OrdersService],
})
export class OrdersModule {}
