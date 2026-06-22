import { Body, Controller, Delete, Get, Param, Patch, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { ReviewsService } from './reviews.service';
import { CreateReviewDto, UpdateReviewDto } from './dto/review.dto';

@ApiTags('Reviews')
@ApiBearerAuth()
@Controller('reviews')
export class ReviewsController {
  constructor(private readonly reviews: ReviewsService) {}

  @Get('my')
  @ApiOperation({ summary: 'List my meal reviews' })
  listMine(@CurrentUser('id') userId: string) {
    return this.reviews.listMine(userId);
  }

  @Post()
  @ApiOperation({ summary: 'Create or update my review for a meal' })
  create(@CurrentUser('id') userId: string, @Body() dto: CreateReviewDto) {
    return this.reviews.create(userId, dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Edit one of my reviews' })
  update(@CurrentUser('id') userId: string, @Param('id') id: string, @Body() dto: UpdateReviewDto) {
    return this.reviews.update(userId, id, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete one of my reviews' })
  remove(@CurrentUser('id') userId: string, @Param('id') id: string) {
    return this.reviews.remove(userId, id);
  }
}

@ApiTags('Reviews')
@ApiBearerAuth()
@Controller('meals')
export class MealReviewsController {
  constructor(private readonly reviews: ReviewsService) {}

  @Get(':id/reviews')
  @ApiOperation({ summary: 'List reviews for a meal' })
  listForMeal(@Param('id') id: string) {
    return this.reviews.listForMeal(id);
  }
}
