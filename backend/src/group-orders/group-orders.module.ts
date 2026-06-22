import { Module } from '@nestjs/common';
import {
  AdminGroupOrdersController,
  CompanyGroupOrdersController,
  GroupOrdersController,
} from './group-orders.controller';
import { GroupOrdersService } from './group-orders.service';

@Module({
  controllers: [
    GroupOrdersController,
    CompanyGroupOrdersController,
    AdminGroupOrdersController,
  ],
  providers: [GroupOrdersService],
  exports: [GroupOrdersService],
})
export class GroupOrdersModule {}
