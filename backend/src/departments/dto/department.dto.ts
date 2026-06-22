import { ApiProperty, ApiPropertyOptional, PartialType } from '@nestjs/swagger';
import { IsNotEmpty, IsOptional, IsString, MaxLength } from 'class-validator';

export class CreateDepartmentDto {
  @ApiProperty({ example: 'Engineering' })
  @IsString()
  @IsNotEmpty()
  @MaxLength(80)
  name!: string;

  @ApiPropertyOptional({ description: 'Company-member id of the department manager' })
  @IsOptional()
  @IsString()
  managerId?: string;
}

export class UpdateDepartmentDto extends PartialType(CreateDepartmentDto) {}
