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

export const INVOICE_STATUSES = ['draft', 'pending', 'paid', 'overdue', 'cancelled'] as const;
export const INVOICE_TYPES = ['order', 'group_order', 'catering', 'meal_prep', 'manual'] as const;

export class InvoiceItemDto {
  @ApiProperty({ example: 'Team lunch — 24 meals' })
  @IsString()
  @IsNotEmpty()
  description!: string;

  @ApiProperty({ example: 24, minimum: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  quantity!: number;

  @ApiProperty({ example: 13.5 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  unitPrice!: number;
}

export class CreateInvoiceDto {
  @ApiProperty({ description: 'Company to bill' })
  @IsString()
  @IsNotEmpty()
  companyId!: string;

  @ApiPropertyOptional({ enum: INVOICE_TYPES, default: 'manual' })
  @IsOptional()
  @IsIn(INVOICE_TYPES)
  type?: (typeof INVOICE_TYPES)[number];

  @ApiProperty({ type: [InvoiceItemDto] })
  @IsArray()
  @ArrayMinSize(1)
  @ValidateNested({ each: true })
  @Type(() => InvoiceItemDto)
  items!: InvoiceItemDto[];

  @ApiPropertyOptional({ description: 'Due date (defaults to INVOICE_DUE_DAYS from now)' })
  @IsOptional()
  @IsDateString()
  dueDate?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  orderId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  cateringRequestId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(500)
  notes?: string;
}

export class UpdateInvoiceStatusDto {
  @ApiProperty({ enum: INVOICE_STATUSES })
  @IsIn(INVOICE_STATUSES)
  status!: (typeof INVOICE_STATUSES)[number];

  @ApiPropertyOptional({ description: 'Payment reference when marking as paid' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  paymentReference?: string;
}

export class InvoiceQueryDto extends PaginationQueryDto {
  @ApiPropertyOptional({ enum: INVOICE_STATUSES })
  @IsOptional()
  @IsIn(INVOICE_STATUSES)
  status?: (typeof INVOICE_STATUSES)[number];

  @ApiPropertyOptional({ description: 'Filter by company id (admin only)' })
  @IsOptional()
  @IsString()
  companyId?: string;
}
