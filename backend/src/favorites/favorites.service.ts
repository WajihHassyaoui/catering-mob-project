import { Injectable, NotFoundException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { serializeMeal } from '../common/serializers/meal.serializer';

const MEAL_INCLUDE = {
  category: true,
  allergens: true,
  dietaryTags: true,
  options: true,
} satisfies Prisma.MealInclude;

@Injectable()
export class FavoritesService {
  constructor(private readonly prisma: PrismaService) {}

  /** All meals the user has favorited, newest first. */
  async list(userId: string) {
    const favorites = await this.prisma.favorite.findMany({
      where: { userId, meal: { deletedAt: null } },
      orderBy: { createdAt: 'desc' },
      include: { meal: { include: MEAL_INCLUDE } },
    });
    return favorites.map((f) => serializeMeal(f.meal));
  }

  /** Idempotently favorite a meal; returns the meal. */
  async add(userId: string, mealId: string) {
    const meal = await this.prisma.meal.findFirst({
      where: { id: mealId, deletedAt: null },
      include: MEAL_INCLUDE,
    });
    if (!meal) throw new NotFoundException('Meal not found');

    await this.prisma.favorite.upsert({
      where: { userId_mealId: { userId, mealId } },
      update: {},
      create: { userId, mealId },
    });
    return serializeMeal(meal);
  }

  async remove(userId: string, mealId: string) {
    await this.prisma.favorite.deleteMany({ where: { userId, mealId } });
    return { message: 'Removed from favorites' };
  }
}
