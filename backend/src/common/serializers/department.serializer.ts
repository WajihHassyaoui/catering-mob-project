import { Department } from '@prisma/client';

export function serializeDepartment(dept: Department, memberCount: number) {
  return {
    id: dept.id,
    companyId: dept.companyId,
    name: dept.name,
    managerId: dept.managerId ?? null,
    memberCount,
  };
}
