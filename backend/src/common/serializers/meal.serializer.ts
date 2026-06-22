import { CateringPackage, MealCategory, Prisma } from '@prisma/client';
import { toNumber, toNumberOr } from '../utils/decimal.util';

export function serializeMealCategory(category: MealCategory) {
  return {
    id: category.id,
    name: category.name,
    iconEmoji: category.iconEmoji ?? null,
    imageUrl: category.imageUrl ?? null,
    isActive: category.isActive,
  };
}

type MealWithRelations = Prisma.MealGetPayload<{
  include: { category: true; allergens: true; dietaryTags: true; options: true };
}>;

export function serializeMeal(meal: MealWithRelations) {
  return {
    id: meal.id,
    name: meal.name,
    description: meal.description,
    price: toNumberOr(meal.price),
    categoryId: meal.categoryId,
    categoryName: meal.category?.name ?? null,
    imageUrl: meal.imageUrl ?? null,
    calories: meal.calories,
    ingredients: meal.ingredients ?? [],
    allergens: (meal.allergens ?? []).map((a) => a.name),
    dietaryTags: (meal.dietaryTags ?? []).map((t) => t.name),
    options: (meal.options ?? []).map((o) => ({
      id: o.id,
      name: o.name,
      groupName: o.groupName ?? null,
      priceDelta: toNumberOr(o.priceDelta),
      isDefault: o.isDefault,
    })),
    preparationTimeMinutes: meal.preparationTimeMinutes,
    isAvailable: meal.isAvailable,
    isFeatured: meal.isFeatured,
    rating: toNumberOr(meal.rating),
    reviewCount: meal.reviewCount,
    createdAt: meal.createdAt,
  };
}

export function serializeCateringPackage(pkg: CateringPackage) {
  return {
    id: pkg.id,
    name: pkg.name,
    description: pkg.description,
    pricePerPerson: toNumberOr(pkg.pricePerPerson),
    minGuests: pkg.minGuests,
    maxGuests: pkg.maxGuests,
    includedItems: pkg.includedItems ?? [],
    imageUrl: pkg.imageUrl ?? null,
    suitableEventTypes: pkg.suitableEventTypes ?? [],
    serviceTypes: pkg.serviceTypes ?? [],
    dietaryOptions: pkg.dietaryOptions ?? [],
    isAvailable: pkg.isAvailable,
  };
}

export { toNumber };
