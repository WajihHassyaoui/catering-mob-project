import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMinSize,
  IsArray,
  IsDateString,
  IsIn,
  IsInt,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { PaginationQueryDto } from '../../common/dto/pagination-query.dto';

export const GROUP_ORDER_STATUSES = [
  'draft',
  'open',
  'closed',
  'confirmed',
  'preparing',
  'delivered',
  'cancelled',
] as const;

export class CreateGroupOrderDto {
  @ApiProperty({ example: 'Friday Team Lunch' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(160)
  name!: string;

  @ApiProperty({ example: '500 Howard St, San Francisco, CA 94105' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(300)
  deliveryAddress!: string;

  @ApiProperty({ example: '2026-06-20T12:00:00.000Z' })
  @IsDateString()
  deliveryDate!: string;

  @ApiProperty({ example: '12:30 PM' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(40)
  deliveryTime!: string;

  @ApiProperty({ example: '2026-06-20T10:00:00.000Z', description: 'Cutoff for submissions' })
  @IsDateString()
  orderDeadline!: string;

  @ApiPropertyOptional({ default: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  maxParticipants?: number;

  @ApiPropertyOptional({ default: true })
  @IsOptional()
  @Type(() => Boolean)
  includeCreator?: boolean;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0.01)
  budgetPerPerson?: number;

  @ApiPropertyOptional({ default: 'invoice' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  paymentMethod?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  menuPackageId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(160)
  menuPackageName?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(300)
  notes?: string;
}

export class JoinGroupOrderDto {
  @ApiProperty({ example: 'LUNCH-7F3KQ' })
  @IsString()
  @IsNotEmpty()
  joinCode!: string;

  @ApiPropertyOptional({ example: 'Engineering' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  department?: string;
}

export class GroupOrderItemDto {
  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  mealId!: string;

  @ApiProperty({ example: 1, minimum: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  quantity!: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(300)
  notes?: string;
}

export class SubmitGroupOrderItemsDto {
  @ApiProperty({ type: [GroupOrderItemDto] })
  @IsArray()
  @ArrayMinSize(1)
  @ValidateNested({ each: true })
  @Type(() => GroupOrderItemDto)
  items!: GroupOrderItemDto[];
}

export class UpdateGroupOrderStatusDto {
  @ApiProperty({ enum: GROUP_ORDER_STATUSES })
  @IsIn(GROUP_ORDER_STATUSES)
  status!: (typeof GROUP_ORDER_STATUSES)[number];
}

export class GroupOrderQueryDto extends PaginationQueryDto {
  @ApiPropertyOptional({ enum: GROUP_ORDER_STATUSES })
  @IsOptional()
  @IsIn(GROUP_ORDER_STATUSES)
  status?: (typeof GROUP_ORDER_STATUSES)[number];
}
