import { Module } from '@nestjs/common';
import {
  AdminCateringController,
  AdminCateringPackagesController,
  CateringController,
  CateringRequestsController,
  CompanyCateringController,
} from './catering.controller';
import { CateringService } from './catering.service';

@Module({
  controllers: [
    CateringController,
    CateringRequestsController,
    CompanyCateringController,
    AdminCateringController,
    AdminCateringPackagesController,
  ],
  providers: [CateringService],
  exports: [CateringService],
})
export class CateringModule {}
