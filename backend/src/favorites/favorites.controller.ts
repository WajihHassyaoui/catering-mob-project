import { Controller, Delete, Get, HttpCode, HttpStatus, Param, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { FavoritesService } from './favorites.service';

@ApiTags('Favorites')
@ApiBearerAuth()
@Controller('favorites')
export class FavoritesController {
  constructor(private readonly favorites: FavoritesService) {}

  @Get()
  @ApiOperation({ summary: 'List my favorite meals' })
  list(@CurrentUser('id') userId: string) {
    return this.favorites.list(userId);
  }

  @Post(':mealId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Add a meal to my favorites (idempotent)' })
  add(@CurrentUser('id') userId: string, @Param('mealId') mealId: string) {
    return this.favorites.add(userId, mealId);
  }

  @Delete(':mealId')
  @ApiOperation({ summary: 'Remove a meal from my favorites' })
  remove(@CurrentUser('id') userId: string, @Param('mealId') mealId: string) {
    return this.favorites.remove(userId, mealId);
  }
}
