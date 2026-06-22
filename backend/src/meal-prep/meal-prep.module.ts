import { Module } from '@nestjs/common';
import {
  AdminMealPrepPackagesController,
  CompanyMealPrepController,
  MealPrepController,
  MealPrepPackagesController,
} from './meal-prep.controller';
import { MealPrepService } from './meal-prep.service';

@Module({
  controllers: [
    MealPrepPackagesController,
    MealPrepController,
    CompanyMealPrepController,
    AdminMealPrepPackagesController,
  ],
  providers: [MealPrepService],
})
export class MealPrepModule {}
