import { Body, Controller, Delete, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { MealsService } from './meals.service';
import { MealQueryDto } from './dto/meal-query.dto';
import { CreateCategoryDto, CreateMealDto, UpdateCategoryDto, UpdateMealDto } from './dto/meal.dto';

@ApiTags('Meals')
@ApiBearerAuth()
@Controller('meals')
export class MealsController {
  constructor(private readonly meals: MealsService) {}

  @Get()
  @ApiOperation({ summary: 'Browse meals with filtering, sorting, search & pagination' })
  list(@Query() query: MealQueryDto) {
    return this.meals.list(query, false);
  }

  @Get('categories')
  @ApiOperation({ summary: 'List active meal categories' })
  categories() {
    return this.meals.listCategories();
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get a single meal' })
  getOne(@Param('id') id: string) {
    return this.meals.getOne(id);
  }
}

@ApiTags('Admin · Meals')
@ApiBearerAuth()
@Controller('admin/meals')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminMealsController {
  constructor(private readonly meals: MealsService) {}

  @Get()
  @ApiOperation({ summary: 'List all meals (incl. unavailable)' })
  list(@Query() query: MealQueryDto) {
    return this.meals.list(query, true);
  }

  @Post()
  @ApiOperation({ summary: 'Create a meal' })
  create(@Body() dto: CreateMealDto) {
    return this.meals.create(dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a meal' })
  update(@Param('id') id: string, @Body() dto: UpdateMealDto) {
    return this.meals.update(id, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Disable / soft-delete a meal' })
  remove(@Param('id') id: string) {
    return this.meals.remove(id);
  }
}

@ApiTags('Admin · Categories')
@ApiBearerAuth()
@Controller('admin/categories')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminCategoriesController {
  constructor(private readonly meals: MealsService) {}

  @Post()
  @ApiOperation({ summary: 'Create a meal category' })
  create(@Body() dto: CreateCategoryDto) {
    return this.meals.createCategory(dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a meal category' })
  update(@Param('id') id: string, @Body() dto: UpdateCategoryDto) {
    return this.meals.updateCategory(id, dto);
  }
}
