import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsArray, IsOptional, IsString, MaxLength } from 'class-validator';

export class UpdateProfileDto {
  @ApiPropertyOptional({ example: 'Alex Morgan' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  fullName?: string;

  @ApiPropertyOptional({ example: '+1 555 123 4567' })
  @IsOptional()
  @IsString()
  @MaxLength(30)
  phone?: string;

  @ApiPropertyOptional({ example: 'https://cdn.example.com/avatars/alex.png' })
  @IsOptional()
  @IsString()
  @MaxLength(400)
  avatarUrl?: string;

  @ApiPropertyOptional({ type: [String], example: ['Vegetarian', 'Low Carb'] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  dietaryPreferences?: string[];

  @ApiPropertyOptional({ type: [String], example: ['Nuts', 'Dairy'] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  allergyTags?: string[];
}
