import { Body, Controller, Get, Param, Patch, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { AdminService } from './admin.service';
import { AdminUserQueryDto, UpdateUserStatusDto } from './dto/admin.dto';

@ApiTags('Admin · Users')
@ApiBearerAuth()
@Controller('admin')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AdminController {
  constructor(private readonly admin: AdminService) {}

  @Get('clients')
  @ApiOperation({ summary: 'List client/employee accounts' })
  listClients(@Query() query: AdminUserQueryDto) {
    return this.admin.listUsers({ ...query, role: query.role ?? 'client' });
  }

  @Get('clients/:id')
  @ApiOperation({ summary: 'Get a client account' })
  getClient(@Param('id') id: string) {
    return this.admin.getUser(id);
  }

  @Get('users')
  @ApiOperation({ summary: 'List all platform users (any role)' })
  listUsers(@Query() query: AdminUserQueryDto) {
    return this.admin.listUsers(query);
  }

  @Patch('clients/:id')
  @ApiOperation({ summary: 'Activate / deactivate a user account' })
  updateUser(
    @CurrentUser() admin: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: UpdateUserStatusDto,
  ) {
    return this.admin.updateUserStatus(admin, id, dto);
  }

  @Get('settings')
  @ApiOperation({ summary: 'Get platform settings' })
  getSettings() {
    return this.admin.getSettings();
  }
}
