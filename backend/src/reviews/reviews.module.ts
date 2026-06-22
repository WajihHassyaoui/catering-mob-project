import { Module } from '@nestjs/common';
import { MealReviewsController, ReviewsController } from './reviews.controller';
import { ReviewsService } from './reviews.service';

@Module({
  controllers: [ReviewsController, MealReviewsController],
  providers: [ReviewsService],
})
export class ReviewsModule {}
