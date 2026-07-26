import { ApiProperty, ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsArray,
  IsBoolean,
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

export const CATERING_STATUSES = [
  'pending',
  'quoted',
  'accepted',
  'rejected',
  'completed',
  'cancelled',
] as const;

export class CreateCateringRequestDto {
  @ApiProperty({ example: 'Jordan Lee' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(120)
  contactPerson!: string;

  @ApiProperty({ example: 'events@techflow.com' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(160)
  workEmail!: string;

  @ApiProperty({ example: '+1 555 123 4567' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(40)
  phone!: string;

  @ApiProperty({ example: 'Corporate Meeting' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(80)
  eventType!: string;

  @ApiProperty({ example: '2026-07-01T00:00:00.000Z' })
  @IsDateString()
  eventDate!: string;

  @ApiProperty({ example: '1:00 PM' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(40)
  eventTime!: string;

  @ApiProperty({ example: 'HQ, 500 Howard St' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  eventLocation!: string;

  @ApiProperty({ example: 40, minimum: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  numberOfGuests!: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  packageId?: string;

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  dietaryRestrictions?: string[];

  @ApiProperty({ example: 'Full-Service Catering' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(80)
  serviceType!: string;

  @ApiProperty({ example: '$2,500 – $5,000' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(60)
  budgetRange!: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  specialRequests?: string;
}

export class QuoteLineItemDto {
  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  description!: string;

  @ApiProperty({ example: 40 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  quantity!: number;

  @ApiProperty({ example: 35 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  unitPrice!: number;

  @ApiProperty({ example: 1400 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  total!: number;
}

export class CreateQuoteDto {
  @ApiProperty({ example: 3200 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  amount!: number;

  @ApiPropertyOptional({ default: 'USD' })
  @IsOptional()
  @IsString()
  @MaxLength(3)
  currency?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;

  @ApiPropertyOptional({ type: [QuoteLineItemDto] })
  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => QuoteLineItemDto)
  lineItems?: QuoteLineItemDto[];

  @ApiPropertyOptional({ example: '2026-06-30T00:00:00.000Z' })
  @IsOptional()
  @IsDateString()
  validUntil?: string;
}

export class UpdateCateringStatusDto {
  @ApiProperty({ enum: CATERING_STATUSES })
  @IsIn(CATERING_STATUSES)
  status!: (typeof CATERING_STATUSES)[number];

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(500)
  adminNotes?: string;
}

export class CateringQueryDto extends PaginationQueryDto {
  @ApiPropertyOptional({ enum: CATERING_STATUSES })
  @IsOptional()
  @IsIn(CATERING_STATUSES)
  status?: (typeof CATERING_STATUSES)[number];
}

export class CreateCateringPackageDto {
  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  @MaxLength(160)
  name!: string;

  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  description!: string;

  @ApiProperty({ example: 45 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  pricePerPerson!: number;

  @ApiProperty({ example: 10 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  minGuests!: number;

  @ApiProperty({ example: 200 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  maxGuests!: number;

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  includedItems?: string[];

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  imageUrl?: string;

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  suitableEventTypes?: string[];

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  serviceTypes?: string[];

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  dietaryOptions?: string[];

  @ApiPropertyOptional({ default: true })
  @IsOptional()
  @IsBoolean()
  isAvailable?: boolean;
}

export class UpdateCateringPackageDto extends PartialType(CreateCateringPackageDto) {}

export class JoinCateringRequestDto {
  @ApiProperty({ example: 'EVT-A3B9X2' })
  @IsString()
  @IsNotEmpty()
  joinCode!: string;
}
