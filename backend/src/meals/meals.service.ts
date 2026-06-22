import { Injectable, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { RedisService } from '../redis/redis.service';
import {
  serializeCateringPackage,
  serializeMeal,
  serializeMealCategory,
} from '../common/serializers/meal.serializer';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { MealQueryDto } from './dto/meal-query.dto';
import { CreateCategoryDto, CreateMealDto, UpdateCategoryDto, UpdateMealDto } from './dto/meal.dto';

const MEAL_INCLUDE = {
  category: true,
  allergens: true,
  dietaryTags: true,
  options: true,
} satisfies Prisma.MealInclude;

const SORTABLE = new Set(['price', 'calories', 'rating', 'createdAt', 'name']);

@Injectable()
export class MealsService {
  private readonly cachePrefix = 'meals';

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly config: ConfigService,
  ) {}

  private get ttl(): number {
    return this.config.get<number>('cache.mealsTtl', 120);
  }

  private buildWhere(query: MealQueryDto, adminView: boolean): Prisma.MealWhereInput {
    const where: Prisma.MealWhereInput = { deletedAt: null };

    if (!adminView) {
      where.isAvailable = true;
    } else if (query.available === 'true' || query.available === 'false') {
      where.isAvailable = query.available === 'true';
    }
    if (query.categoryId) where.categoryId = query.categoryId;
    if (query.featured === 'true') where.isFeatured = true;

    if (query.minPrice !== undefined || query.maxPrice !== undefined) {
      where.price = {
        ...(query.minPrice !== undefined ? { gte: query.minPrice } : {}),
        ...(query.maxPrice !== undefined ? { lte: query.maxPrice } : {}),
      };
    }
    if (query.minCalories !== undefined || query.maxCalories !== undefined) {
      where.calories = {
        ...(query.minCalories !== undefined ? { gte: query.minCalories } : {}),
        ...(query.maxCalories !== undefined ? { lte: query.maxCalories } : {}),
      };
    }
    if (query.search) {
      where.OR = [
        { name: { contains: query.search, mode: 'insensitive' } },
        { description: { contains: query.search, mode: 'insensitive' } },
      ];
    }
    // Require ALL selected dietary tags.
    if (query.dietaryTags?.length) {
      where.AND = query.dietaryTags.map((name) => ({ dietaryTags: { some: { name } } }));
    }
    // Exclude meals containing ANY selected allergen.
    if (query.allergens?.length) {
      where.NOT = { allergens: { some: { name: { in: query.allergens } } } };
    }
    return where;
  }

  async list(query: MealQueryDto, adminView = false) {
    const { page, limit, skip, take } = resolvePagination(query);
    const sortBy = query.sortBy && SORTABLE.has(query.sortBy) ? query.sortBy : 'createdAt';
    const orderBy = { [sortBy]: query.sortOrder } as Prisma.MealOrderByWithRelationInput;
    const where = this.buildWhere(query, adminView);

    const compute = async () => {
      const [meals, total] = await this.prisma.$transaction([
        this.prisma.meal.findMany({ where, include: MEAL_INCLUDE, orderBy, skip, take }),
        this.prisma.meal.count({ where }),
      ]);
      return buildPaginatedResult(meals.map(serializeMeal), total, page, limit);
    };

    // Cache public catalog reads only (admin views must always be fresh).
    if (adminView) return compute();
    const cacheKey = `${this.cachePrefix}:list:${Buffer.from(
      JSON.stringify({ where, orderBy, page, limit }),
    ).toString('base64')}`;
    return this.redis.cacheAside(cacheKey, this.ttl, compute);
  }

  async getOne(id: string) {
    return this.redis.cacheAside(`${this.cachePrefix}:one:${id}`, this.ttl, async () => {
      const meal = await this.prisma.meal.findFirst({
        where: { id, deletedAt: null },
        include: MEAL_INCLUDE,
      });
      if (!meal) throw new NotFoundException('Meal not found');
      return serializeMeal(meal);
    });
  }

  async listCategories() {
    return this.redis.cacheAside(`${this.cachePrefix}:categories`, this.ttl, async () => {
      const categories = await this.prisma.mealCategory.findMany({
        where: { isActive: true },
        orderBy: [{ sortOrder: 'asc' }, { name: 'asc' }],
      });
      return categories.map(serializeMealCategory);
    });
  }

  // ── Admin ──────────────────────────────────────────────────────────────────

  async create(dto: CreateMealDto) {
    const meal = await this.prisma.meal.create({
      data: {
        name: dto.name,
        description: dto.description,
        price: dto.price,
        categoryId: dto.categoryId,
        imageUrl: dto.imageUrl,
        calories: dto.calories ?? 0,
        ingredients: dto.ingredients ?? [],
        preparationTimeMinutes: dto.preparationTimeMinutes ?? 30,
        isAvailable: dto.isAvailable ?? true,
        isFeatured: dto.isFeatured ?? false,
        allergens: this.connectByName(dto.allergens),
        dietaryTags: this.connectByName(dto.dietaryTags),
        options: dto.options?.length
          ? {
              create: dto.options.map((o) => ({
                name: o.name,
                groupName: o.groupName,
                priceDelta: o.priceDelta ?? 0,
                isDefault: o.isDefault ?? false,
              })),
            }
          : undefined,
      },
      include: MEAL_INCLUDE,
    });
    await this.invalidate();
    return serializeMeal(meal);
  }

  async update(id: string, dto: UpdateMealDto) {
    await this.assertExists(id);
    const meal = await this.prisma.$transaction(async (tx) => {
      if (dto.options) {
        await tx.mealOption.deleteMany({ where: { mealId: id } });
      }
      return tx.meal.update({
        where: { id },
        data: {
          name: dto.name,
          description: dto.description,
          price: dto.price,
          categoryId: dto.categoryId,
          imageUrl: dto.imageUrl,
          calories: dto.calories,
          ingredients: dto.ingredients,
          preparationTimeMinutes: dto.preparationTimeMinutes,
          isAvailable: dto.isAvailable,
          isFeatured: dto.isFeatured,
          ...(dto.allergens ? { allergens: { set: [], ...this.connectByName(dto.allergens) } } : {}),
          ...(dto.dietaryTags
            ? { dietaryTags: { set: [], ...this.connectByName(dto.dietaryTags) } }
            : {}),
          ...(dto.options?.length
            ? {
                options: {
                  create: dto.options.map((o) => ({
                    name: o.name,
                    groupName: o.groupName,
                    priceDelta: o.priceDelta ?? 0,
                    isDefault: o.isDefault ?? false,
                  })),
                },
              }
            : {}),
        },
        include: MEAL_INCLUDE,
      });
    });
    await this.invalidate();
    return serializeMeal(meal);
  }

  async remove(id: string) {
    await this.assertExists(id);
    // Soft delete + take it off the menu.
    await this.prisma.meal.update({
      where: { id },
      data: { deletedAt: new Date(), isAvailable: false },
    });
    await this.invalidate();
    return { message: 'Meal removed' };
  }

  async createCategory(dto: CreateCategoryDto) {
    const category = await this.prisma.mealCategory.create({
      data: {
        name: dto.name,
        iconEmoji: dto.iconEmoji,
        imageUrl: dto.imageUrl,
        isActive: dto.isActive ?? true,
        sortOrder: dto.sortOrder ?? 0,
      },
    });
    await this.invalidate();
    return serializeMealCategory(category);
  }

  async updateCategory(id: string, dto: UpdateCategoryDto) {
    const category = await this.prisma.mealCategory.update({ where: { id }, data: { ...dto } });
    await this.invalidate();
    return serializeMealCategory(category);
  }

  // ── Catering packages (catalog read; admin CRUD lives in CateringModule) ────

  async listCateringPackages() {
    const packages = await this.prisma.cateringPackage.findMany({
      where: { isAvailable: true, deletedAt: null },
      orderBy: { pricePerPerson: 'asc' },
    });
    return packages.map(serializeCateringPackage);
  }

  // ── helpers ─────────────────────────────────────────────────────────────────

  private connectByName(names?: string[]) {
    if (!names?.length) return undefined;
    const unique = [...new Set(names.map((n) => n.trim()).filter(Boolean))];
    return {
      connectOrCreate: unique.map((name) => ({ where: { name }, create: { name } })),
    };
  }

  private async assertExists(id: string): Promise<void> {
    const meal = await this.prisma.meal.findFirst({ where: { id, deletedAt: null }, select: { id: true } });
    if (!meal) throw new NotFoundException('Meal not found');
  }

  private async invalidate(): Promise<void> {
    await this.redis.delByPattern(`${this.cachePrefix}:*`);
  }
}
