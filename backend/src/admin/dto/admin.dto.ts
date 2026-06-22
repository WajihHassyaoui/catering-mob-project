import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsBoolean, IsIn, IsOptional } from 'class-validator';
import { PaginationQueryDto } from '../../common/dto/pagination-query.dto';

export class AdminUserQueryDto extends PaginationQueryDto {
  @ApiPropertyOptional({ enum: ['client', 'company', 'admin'] })
  @IsOptional()
  @IsIn(['client', 'company', 'admin'])
  role?: 'client' | 'company' | 'admin';
}

export class UpdateUserStatusDto {
  @ApiPropertyOptional({ description: 'Activate or deactivate the account' })
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}
