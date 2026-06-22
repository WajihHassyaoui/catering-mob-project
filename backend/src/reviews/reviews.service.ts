import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { serializeReview } from '../common/serializers/review.serializer';
import { CreateReviewDto, UpdateReviewDto } from './dto/review.dto';

const WITH_MEAL = { meal: { select: { name: true } } } satisfies Prisma.ReviewInclude;

@Injectable()
export class ReviewsService {
  constructor(private readonly prisma: PrismaService) {}

  async listMine(userId: string) {
    const reviews = await this.prisma.review.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      include: WITH_MEAL,
    });
    return reviews.map(serializeReview);
  }

  async listForMeal(mealId: string) {
    const reviews = await this.prisma.review.findMany({
      where: { mealId },
      orderBy: { createdAt: 'desc' },
      include: WITH_MEAL,
    });
    return reviews.map(serializeReview);
  }

  /** Create (or replace) the user's review for a meal, then refresh the meal's aggregate rating. */
  async create(userId: string, dto: CreateReviewDto) {
    const meal = await this.prisma.meal.findFirst({
      where: { id: dto.mealId, deletedAt: null },
      select: { id: true },
    });
    if (!meal) throw new NotFoundException('Meal not found');

    const review = await this.prisma.$transaction(async (tx) => {
      const saved = await tx.review.upsert({
        where: { userId_mealId: { userId, mealId: dto.mealId } },
        update: { rating: dto.rating, comment: dto.comment },
        create: { userId, mealId: dto.mealId, rating: dto.rating, comment: dto.comment },
        include: WITH_MEAL,
      });
      await this.recompute(dto.mealId, tx);
      return saved;
    });
    return serializeReview(review);
  }

  async update(userId: string, id: string, dto: UpdateReviewDto) {
    const existing = await this.prisma.review.findUnique({ where: { id } });
    if (!existing) throw new NotFoundException('Review not found');
    if (existing.userId !== userId) throw new ForbiddenException('Not your review');

    const review = await this.prisma.$transaction(async (tx) => {
      const saved = await tx.review.update({
        where: { id },
        data: {
          ...(dto.rating !== undefined ? { rating: dto.rating } : {}),
          ...(dto.comment !== undefined ? { comment: dto.comment } : {}),
        },
        include: WITH_MEAL,
      });
      await this.recompute(existing.mealId, tx);
      return saved;
    });
    return serializeReview(review);
  }

  async remove(userId: string, id: string) {
    const existing = await this.prisma.review.findUnique({ where: { id } });
    if (!existing) throw new NotFoundException('Review not found');
    if (existing.userId !== userId) throw new ForbiddenException('Not your review');

    await this.prisma.$transaction(async (tx) => {
      await tx.review.delete({ where: { id } });
      await this.recompute(existing.mealId, tx);
    });
    return { message: 'Review deleted' };
  }

  /** Recompute the meal's average rating + review count from its reviews. */
  private async recompute(mealId: string, tx: Prisma.TransactionClient): Promise<void> {
    const agg = await tx.review.aggregate({
      where: { mealId },
      _avg: { rating: true },
      _count: { _all: true },
    });
    await tx.meal.update({
      where: { id: mealId },
      data: {
        rating: new Prisma.Decimal((agg._avg.rating ?? 0).toFixed(2)),
        reviewCount: agg._count._all,
      },
    });
  }
}
