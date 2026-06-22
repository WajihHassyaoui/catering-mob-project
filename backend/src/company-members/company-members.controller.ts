import { Body, Controller, Delete, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { CompanyApprovedGuard } from '../common/guards/company-approved.guard';
import { PaginationQueryDto } from '../common/dto/pagination-query.dto';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { CompanyMembersService } from './company-members.service';
import { InviteMemberDto, UpdateMemberDto } from './dto/member.dto';

@ApiTags('Company · Members')
@ApiBearerAuth()
@Controller(['company/members', 'companies/me/members'])
@UseGuards(RolesGuard, CompanyApprovedGuard)
@Roles(UserRole.COMPANY_ADMIN)
export class CompanyMembersController {
  constructor(private readonly members: CompanyMembersService) {}

  @Get()
  @ApiOperation({ summary: 'List company members' })
  list(@CurrentUser() user: AuthenticatedUser, @Query() query: PaginationQueryDto) {
    return this.members.list(user, query);
  }

  @Post('invite')
  @ApiOperation({ summary: 'Invite an employee to the company' })
  invite(@CurrentUser() user: AuthenticatedUser, @Body() dto: InviteMemberDto) {
    return this.members.invite(user, dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a member (role, permissions, spending limit, status)' })
  update(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: UpdateMemberDto,
  ) {
    return this.members.update(user, id, dto);
  }

  @Patch(':id/permissions')
  @ApiOperation({ summary: 'Update only a member’s permissions' })
  updatePermissions(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: UpdateMemberDto,
  ) {
    return this.members.update(user, id, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Remove a member from the company' })
  remove(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    return this.members.remove(user, id);
  }
}
