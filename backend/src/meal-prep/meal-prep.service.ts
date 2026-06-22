import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { MealPrepStatus, Prisma, UserRole } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import {
  serializeMealPrepPackage,
  serializeMealPrepPlan,
} from '../common/serializers/meal-prep.serializer';
import {
  CreateMealPrepPackageDto,
  CreateMealPrepPlanDto,
  UpdateMealPrepPackageDto,
  UpdateMealPrepPlanDto,
} from './dto/meal-prep.dto';

const PLAN_INCLUDE = { company: { select: { name: true } } } satisfies Prisma.MealPrepPlanInclude;

const toStatus = (s?: string): MealPrepStatus | undefined =>
  s ? (s.toUpperCase() as MealPrepStatus) : undefined;

@Injectable()
export class MealPrepService {
  constructor(private readonly prisma: PrismaService) {}

  // ── Packages (catalog) ──────────────────────────────────────────────────────

  async listPackages() {
    const packages = await this.prisma.mealPrepPackage.findMany({
      where: { isActive: true, deletedAt: null },
      orderBy: { price: 'asc' },
    });
    return packages.map(serializeMealPrepPackage);
  }

  async listAllPackages() {
    const packages = await this.prisma.mealPrepPackage.findMany({
      where: { deletedAt: null },
      orderBy: { createdAt: 'desc' },
    });
    return packages.map(serializeMealPrepPackage);
  }

  async createPackage(dto: CreateMealPrepPackageDto) {
    const pkg = await this.prisma.mealPrepPackage.create({
      data: {
        name: dto.name,
        description: dto.description,
        duration: dto.duration,
        mealsPerDay: dto.mealsPerDay ?? 1,
        price: new Prisma.Decimal(dto.price),
        mealCategories: dto.mealCategories ?? [],
        dietaryOptions: dto.dietaryOptions ?? [],
        deliveryDays: dto.deliveryDays ?? [],
        imageUrl: dto.imageUrl,
        isActive: dto.isActive ?? true,
      },
    });
    return serializeMealPrepPackage(pkg);
  }

  async updatePackage(id: string, dto: UpdateMealPrepPackageDto) {
    await this.assertPackage(id);
    const pkg = await this.prisma.mealPrepPackage.update({
      where: { id },
      data: {
        name: dto.name,
        description: dto.description,
        duration: dto.duration,
        mealsPerDay: dto.mealsPerDay,
        price: dto.price !== undefined ? new Prisma.Decimal(dto.price) : undefined,
        mealCategories: dto.mealCategories,
        dietaryOptions: dto.dietaryOptions,
        deliveryDays: dto.deliveryDays,
        imageUrl: dto.imageUrl,
        isActive: dto.isActive,
      },
    });
    return serializeMealPrepPackage(pkg);
  }

  async removePackage(id: string) {
    await this.assertPackage(id);
    await this.prisma.mealPrepPackage.update({
      where: { id },
      data: { deletedAt: new Date(), isActive: false },
    });
    return { message: 'Meal prep package removed' };
  }

  // ── Plans ─────────────────────────────────────────────────────────────────

  async listMyPlans(user: AuthenticatedUser) {
    const plans = await this.prisma.mealPrepPlan.findMany({
      where: {
        deletedAt: null,
        OR: [{ creatorId: user.id }, ...(user.companyId ? [{ companyId: user.companyId }] : [])],
      },
      orderBy: { createdAt: 'desc' },
      include: PLAN_INCLUDE,
    });
    return plans.map(serializeMealPrepPlan);
  }

  async listCompanyPlans(user: AuthenticatedUser) {
    const plans = await this.prisma.mealPrepPlan.findMany({
      where: { companyId: user.companyId, deletedAt: null },
      orderBy: { createdAt: 'desc' },
      include: PLAN_INCLUDE,
    });
    return plans.map(serializeMealPrepPlan);
  }

  async getPlan(user: AuthenticatedUser, id: string) {
    const plan = await this.prisma.mealPrepPlan.findFirst({
      where: { id, deletedAt: null },
      include: PLAN_INCLUDE,
    });
    if (!plan) throw new NotFoundException('Meal prep plan not found');
    this.assertAccess(user, plan);
    return serializeMealPrepPlan(plan);
  }

  async createPlan(user: AuthenticatedUser, dto: CreateMealPrepPlanDto) {
    let packageName = dto.packageName ?? null;
    if (dto.packageId) {
      const pkg = await this.prisma.mealPrepPackage.findUnique({
        where: { id: dto.packageId },
        select: { name: true },
      });
      if (pkg) packageName = pkg.name;
    }

    const plan = await this.prisma.mealPrepPlan.create({
      data: {
        name: dto.name,
        companyId: user.companyId,
        creatorId: user.id,
        packageId: dto.packageId ?? null,
        packageName,
        duration: dto.duration,
        mealsPerDay: dto.mealsPerDay ?? 1,
        includesBreakfast: dto.includesBreakfast ?? false,
        includesLunch: dto.includesLunch ?? true,
        includesDinner: dto.includesDinner ?? false,
        dietaryPreferences: dto.dietaryPreferences ?? [],
        allergies: dto.allergies ?? [],
        calorieTarget: dto.calorieTarget,
        deliveryDays: dto.deliveryDays ?? [],
        deliveryAddress: dto.deliveryAddress,
        budget: dto.budget !== undefined ? new Prisma.Decimal(dto.budget) : null,
        assignedEmployeeIds: dto.assignedEmployeeIds ?? [],
        notes: dto.notes,
        status: toStatus(dto.status) ?? MealPrepStatus.ACTIVE,
        startDate: new Date(dto.startDate),
        endDate: dto.endDate ? new Date(dto.endDate) : null,
        nextDelivery: dto.nextDelivery ? new Date(dto.nextDelivery) : null,
      },
      include: PLAN_INCLUDE,
    });
    return serializeMealPrepPlan(plan);
  }

  async updatePlan(user: AuthenticatedUser, id: string, dto: UpdateMealPrepPlanDto) {
    const existing = await this.prisma.mealPrepPlan.findFirst({ where: { id, deletedAt: null } });
    if (!existing) throw new NotFoundException('Meal prep plan not found');
    this.assertAccess(user, existing);

    const plan = await this.prisma.mealPrepPlan.update({
      where: { id },
      data: {
        name: dto.name,
        packageId: dto.packageId,
        packageName: dto.packageName,
        duration: dto.duration,
        mealsPerDay: dto.mealsPerDay,
        includesBreakfast: dto.includesBreakfast,
        includesLunch: dto.includesLunch,
        includesDinner: dto.includesDinner,
        dietaryPreferences: dto.dietaryPreferences,
        allergies: dto.allergies,
        calorieTarget: dto.calorieTarget,
        deliveryDays: dto.deliveryDays,
        deliveryAddress: dto.deliveryAddress,
        assignedEmployeeIds: dto.assignedEmployeeIds,
        notes: dto.notes,
        status: toStatus(dto.status),
        budget: dto.budget !== undefined ? new Prisma.Decimal(dto.budget) : undefined,
        startDate: dto.startDate ? new Date(dto.startDate) : undefined,
        endDate: dto.endDate !== undefined ? (dto.endDate ? new Date(dto.endDate) : null) : undefined,
        nextDelivery:
          dto.nextDelivery !== undefined ? (dto.nextDelivery ? new Date(dto.nextDelivery) : null) : undefined,
      },
      include: PLAN_INCLUDE,
    });
    return serializeMealPrepPlan(plan);
  }

  // ── helpers ─────────────────────────────────────────────────────────────────

  private assertAccess(user: AuthenticatedUser, plan: { creatorId: string; companyId: string | null }): void {
    const allowed =
      user.role === UserRole.PLATTER_ADMIN ||
      plan.creatorId === user.id ||
      (plan.companyId !== null && plan.companyId === user.companyId);
    if (!allowed) throw new ForbiddenException('You do not have access to this meal prep plan');
  }

  private async assertPackage(id: string): Promise<void> {
    const pkg = await this.prisma.mealPrepPackage.findFirst({
      where: { id, deletedAt: null },
      select: { id: true },
    });
    if (!pkg) throw new NotFoundException('Meal prep package not found');
  }
}
