import { Body, Controller, Delete, Get, Param, Patch, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { CompanyApprovedGuard } from '../common/guards/company-approved.guard';
import { DepartmentsService } from './departments.service';
import { CreateDepartmentDto, UpdateDepartmentDto } from './dto/department.dto';

@ApiTags('Company · Departments')
@ApiBearerAuth()
@Controller('company/departments')
@UseGuards(RolesGuard, CompanyApprovedGuard)
@Roles(UserRole.COMPANY_ADMIN)
export class DepartmentsController {
  constructor(private readonly departments: DepartmentsService) {}

  @Get()
  @ApiOperation({ summary: 'List my company departments' })
  list(@CurrentUser('companyId') companyId: string) {
    return this.departments.list(companyId);
  }

  @Post()
  @ApiOperation({ summary: 'Create a department' })
  create(@CurrentUser('companyId') companyId: string, @Body() dto: CreateDepartmentDto) {
    return this.departments.create(companyId, dto);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update a department' })
  update(
    @CurrentUser('companyId') companyId: string,
    @Param('id') id: string,
    @Body() dto: UpdateDepartmentDto,
  ) {
    return this.departments.update(companyId, id, dto);
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete a department' })
  remove(@CurrentUser('companyId') companyId: string, @Param('id') id: string) {
    return this.departments.remove(companyId, id);
  }
}
