import { MealPrepPackage, Prisma } from '@prisma/client';
import { toNumber, toNumberOr } from '../utils/decimal.util';

export function serializeMealPrepPackage(pkg: MealPrepPackage) {
  return {
    id: pkg.id,
    name: pkg.name,
    description: pkg.description,
    duration: pkg.duration,
    mealsPerDay: pkg.mealsPerDay,
    price: toNumberOr(pkg.price),
    mealCategories: pkg.mealCategories ?? [],
    dietaryOptions: pkg.dietaryOptions ?? [],
    deliveryDays: pkg.deliveryDays ?? [],
    imageUrl: pkg.imageUrl ?? null,
    isActive: pkg.isActive,
  };
}

type PlanWithRelations = Prisma.MealPrepPlanGetPayload<{
  include: { company: { select: { name: true } } };
}>;

export function serializeMealPrepPlan(plan: PlanWithRelations) {
  return {
    id: plan.id,
    name: plan.name,
    companyId: plan.companyId ?? null,
    companyName: plan.company?.name ?? null,
    creatorId: plan.creatorId,
    packageId: plan.packageId ?? null,
    packageName: plan.packageName ?? null,
    duration: plan.duration,
    mealsPerDay: plan.mealsPerDay,
    includesBreakfast: plan.includesBreakfast,
    includesLunch: plan.includesLunch,
    includesDinner: plan.includesDinner,
    dietaryPreferences: plan.dietaryPreferences ?? [],
    allergies: plan.allergies ?? [],
    calorieTarget: plan.calorieTarget ?? null,
    deliveryDays: plan.deliveryDays ?? [],
    deliveryAddress: plan.deliveryAddress,
    budget: toNumber(plan.budget),
    assignedEmployeeIds: plan.assignedEmployeeIds ?? [],
    notes: plan.notes ?? null,
    status: plan.status.toLowerCase(),
    startDate: plan.startDate,
    endDate: plan.endDate,
    nextDelivery: plan.nextDelivery,
    createdAt: plan.createdAt,
  };
}
