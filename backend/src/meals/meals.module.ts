import { Module } from '@nestjs/common';
import {
  AdminCategoriesController,
  AdminMealsController,
  MealsController,
} from './meals.controller';
import { MealsService } from './meals.service';

@Module({
  controllers: [MealsController, AdminMealsController, AdminCategoriesController],
  providers: [MealsService],
  exports: [MealsService],
})
export class MealsModule {}
