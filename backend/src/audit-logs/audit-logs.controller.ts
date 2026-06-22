import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UserRole } from '@prisma/client';
import { Roles } from '../common/decorators/roles.decorator';
import { RolesGuard } from '../common/guards/roles.guard';
import { PaginationQueryDto } from '../common/dto/pagination-query.dto';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { PrismaService } from '../prisma/prisma.service';

@ApiTags('Admin · Audit Logs')
@ApiBearerAuth()
@Controller('admin/audit-logs')
@UseGuards(RolesGuard)
@Roles(UserRole.PLATTER_ADMIN)
export class AuditLogsController {
  constructor(private readonly prisma: PrismaService) {}

  @Get()
  @ApiOperation({ summary: 'List platform audit logs (PLATTER_ADMIN only)' })
  async list(@Query() query: PaginationQueryDto & { entityType?: string; companyId?: string }) {
    const { page, limit, skip, take } = resolvePagination(query);
    const where = {
      ...(query.entityType ? { entityType: query.entityType } : {}),
      ...(query.companyId ? { companyId: query.companyId } : {}),
    };

    const [rows, total] = await this.prisma.$transaction([
      this.prisma.auditLog.findMany({ where, orderBy: { createdAt: 'desc' }, skip, take }),
      this.prisma.auditLog.count({ where }),
    ]);

    return buildPaginatedResult(rows, total, page, limit);
  }
}
