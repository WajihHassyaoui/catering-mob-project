import { Prisma } from '@prisma/client';
import { toNumber, toNumberOr } from '../utils/decimal.util';

type ParticipantWithRelations = Prisma.GroupOrderParticipantGetPayload<{
  include: { user: { select: { fullName: true; avatarUrl: true } }; items: true };
}>;

export function serializeGroupOrderParticipant(p: ParticipantWithRelations) {
  return {
    id: p.id,
    userId: p.userId,
    userName: p.user?.fullName ?? '',
    userAvatar: p.user?.avatarUrl ?? null,
    department: p.department ?? null,
    mealSelections: (p.items ?? []).map((item) => ({
      mealId: item.mealId,
      mealName: item.mealName,
      quantity: item.quantity,
      unitPrice: toNumberOr(item.unitPrice),
      notes: item.notes ?? null,
    })),
    hasSubmitted: p.hasSubmitted,
    submittedAt: p.submittedAt,
  };
}

type GroupOrderWithRelations = Prisma.GroupOrderGetPayload<{
  include: {
    creator: { select: { fullName: true } };
    company: { select: { name: true } };
    participants: {
      include: { user: { select: { fullName: true; avatarUrl: true } }; items: true };
    };
  };
}>;

export function serializeGroupOrder(go: GroupOrderWithRelations) {
  const participants = go.participants ?? [];
  return {
    id: go.id,
    name: go.name,
    creatorId: go.creatorId,
    creatorName: go.creator?.fullName ?? '',
    companyId: go.companyId ?? null,
    companyName: go.company?.name ?? null,
    status: go.status.toLowerCase(),
    menuPackageId: go.menuPackageId ?? null,
    menuPackageName: go.menuPackageName ?? null,
    deliveryAddress: go.deliveryAddress,
    deliveryDate: go.deliveryDate,
    deliveryTime: go.deliveryTime,
    orderDeadline: go.orderDeadline,
    joinCode: go.joinCode,
    participantCount: participants.length,
    maxParticipants: go.maxParticipants,
    budgetPerPerson: toNumber(go.budgetPerPerson),
    participants: participants.map(serializeGroupOrderParticipant),
    estimatedTotal: toNumber(go.estimatedTotal),
    paymentMethod: go.paymentMethod,
    notes: go.notes ?? null,
    createdAt: go.createdAt,
  };
}
