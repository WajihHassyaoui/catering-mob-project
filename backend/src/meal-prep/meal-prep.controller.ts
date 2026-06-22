import { Body, Controller, Delete, Get, Param, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { CompanyApprovedGuard } from '../common/guards/company-approved.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { MealPrepService } from './meal-prep.service';
import {
  CreateMealPrepPackageDto,
  CreateMealPrepPlanDto,
  UpdateMealPrepPackageDto,
  UpdateMealPrepPlanDto,
} from './dto/meal-prep.dto';

@ApiTags('Meal Prep')
@ApiBearerAuth()
@Controller('meal-prep-packages')
export class MealPrepPackagesController {
  constructor(private readonly mealPrep: MealPrepService) {}

  @Get()
  @ApiOperation({ summary: 'List active meal prep packages' })
  list() {
    return this.mealPrep.listPackages();
  }
}

@ApiTags('Meal Prep')
@ApiBearerAuth()
@Controller('meal-prep')
export class MealPrepController {
  constructor(private readonly mealPrep: MealPrepService) {}

  @Get('my')
  @ApiOperation({ summary: 'List my meal prep plans (mine or my company\'s)' })
  listMine(@CurrentUser() user: AuthenticatedUser) {
    return this.mealPrep.listMyPlans(user);
  }
}

@ApiTags('Company · Meal Prep')
@ApiBearerAuth()
@Controller('company/meal-prep')
@UseGuards(RolesGuard, CompanyApprovedGuard)
@Roles(UserRole.COMPANY_ADMIN)
export class CompanyMealPrepController {
  constructor(private readonly mealPrep: MealPrepService) {}

  @Get()
  @ApiOperation({ summary: 'List my company meal prep plans' })
  list(@CurrentUser() user: AuthenticatedUser) {
    return this.mealPrep.listCompanyPlans(user);
  }

  @Post()
  @ApiOperation({ summary: 'Create a company meal prep plan' })
  create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateMealPrepPlanDto) {
    return this.mealPrep.createPlan(user, dto);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a meal prep plan' })
  getOne(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.mealPrep.getPlan(user, id);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a meal prep plan' })
  update(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: UpdateMealPrepPlanDto,
  ) {
    return this.mealPrep.updatePlan(user, id, dto);
  }
}

@ApiTags('Admin · Meal Prep Packages')
@ApiBearerAuth()
@Controller('admin/meal-prep-packages')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminMealPrepPackagesController {
  constructor(private readonly mealPrep: MealPrepService) {}

  @Get()
  @ApiOperation({ summary: 'List all meal prep packages (incl. inactive)' })
  list() {
    return this.mealPrep.listAllPackages();
  }

  @Post()
  @ApiOperation({ summary: 'Create a meal prep package' })
  create(@Body() dto: CreateMealPrepPackageDto) {
    return this.mealPrep.createPackage(dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a meal prep package' })
  update(@Param('id') id: string, @Body() dto: UpdateMealPrepPackageDto) {
    return this.mealPrep.updatePackage(id, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Disable / soft-delete a meal prep package' })
  remove(@Param('id') id: string) {
    return this.mealPrep.removePackage(id);
  }
}
