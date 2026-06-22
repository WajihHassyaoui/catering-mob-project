import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { serializeDepartment } from '../common/serializers/department.serializer';
import { CreateDepartmentDto, UpdateDepartmentDto } from './dto/department.dto';

@Injectable()
export class DepartmentsService {
  constructor(private readonly prisma: PrismaService) {}

  /** Departments for a company, each with a derived member count. */
  async list(companyId: string) {
    const [depts, members] = await this.prisma.$transaction([
      this.prisma.department.findMany({ where: { companyId }, orderBy: { name: 'asc' } }),
      this.prisma.companyMember.findMany({ where: { companyId }, select: { department: true } }),
    ]);

    const countByName = new Map<string, number>();
    for (const m of members) {
      if (m.department) countByName.set(m.department, (countByName.get(m.department) ?? 0) + 1);
    }
    return depts.map((d) => serializeDepartment(d, countByName.get(d.name) ?? 0));
  }

  async create(companyId: string, dto: CreateDepartmentDto) {
    const name = dto.name.trim();
    const existing = await this.prisma.department.findFirst({ where: { companyId, name } });
    if (existing) throw new ConflictException('A department with that name already exists');

    const dept = await this.prisma.department.create({
      data: { companyId, name, managerId: dto.managerId ?? null },
    });
    const memberCount = await this.prisma.companyMember.count({ where: { companyId, department: name } });
    return serializeDepartment(dept, memberCount);
  }

  async update(companyId: string, id: string, dto: UpdateDepartmentDto) {
    await this.assertOwned(companyId, id);
    const dept = await this.prisma.department.update({
      where: { id },
      data: {
        name: dto.name?.trim(),
        managerId: dto.managerId,
      },
    });
    const memberCount = await this.prisma.companyMember.count({
      where: { companyId, department: dept.name },
    });
    return serializeDepartment(dept, memberCount);
  }

  async remove(companyId: string, id: string) {
    await this.assertOwned(companyId, id);
    await this.prisma.department.delete({ where: { id } });
    return { message: 'Department deleted' };
  }

  private async assertOwned(companyId: string, id: string): Promise<void> {
    const dept = await this.prisma.department.findUnique({
      where: { id },
      select: { companyId: true },
    });
    if (!dept || dept.companyId !== companyId) throw new NotFoundException('Department not found');
  }
}
