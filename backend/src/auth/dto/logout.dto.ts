import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString } from 'class-validator';

export class LogoutDto {
  @ApiPropertyOptional({ description: 'The refresh token to revoke (snake_case `refresh_token`).' })
  @IsOptional()
  @IsString()
  refreshToken?: string;
}
