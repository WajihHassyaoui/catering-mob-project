import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsEmail,
  IsIn,
  IsNumber,
  IsObject,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';

export class InviteMemberDto {
  @ApiProperty({ example: 'employee@techflow.com' })
  @IsEmail()
  email!: string;

  @ApiPropertyOptional({ example: 'Jamie Rivera' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  fullName?: string;

  @ApiPropertyOptional({ example: 'Engineering' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  department?: string;

  @ApiPropertyOptional({ example: 'Employee' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  roleInCompany?: string;

  @ApiPropertyOptional({ example: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  spendingLimit?: number;

  @ApiPropertyOptional({
    description: 'Permission flags (snake_case) — merged onto employee defaults',
    type: Object,
    example: { can_request_catering: true, can_view_company_orders: true },
  })
  @IsOptional()
  @IsObject()
  permissions?: Record<string, boolean>;
}

export class UpdateMemberDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(80)
  department?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(80)
  roleInCompany?: string;

  @ApiPropertyOptional({ enum: ['active', 'invited', 'suspended'] })
  @IsOptional()
  @IsIn(['active', 'invited', 'suspended'])
  status?: 'active' | 'invited' | 'suspended';

  @ApiPropertyOptional({ example: 75 })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  spendingLimit?: number;

  @ApiPropertyOptional({ type: Object, example: { can_manage_billing: true } })
  @IsOptional()
  @IsObject()
  permissions?: Record<string, boolean>;
}
