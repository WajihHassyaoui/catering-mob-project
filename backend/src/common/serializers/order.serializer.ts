import { OrderItem, Prisma } from '@prisma/client';
import { toNumber, toNumberOr } from '../utils/decimal.util';

export function serializeOrderItem(item: OrderItem) {
  return {
    id: item.id,
    mealId: item.mealId,
    mealName: item.mealName,
    mealImageUrl: item.mealImageUrl ?? null,
    unitPrice: toNumberOr(item.unitPrice),
    quantity: item.quantity,
    notes: item.notes ?? null,
  };
}

type OrderWithRelations = Prisma.OrderGetPayload<{
  include: {
    items: true;
    company: { select: { name: true } };
    statusLogs: true;
  };
}>;

export function serializeOrder(order: OrderWithRelations) {
  const statusLogs = [...(order.statusLogs ?? [])].sort(
    (a, b) => a.createdAt.getTime() - b.createdAt.getTime(),
  );

  return {
    id: order.id,
    orderNumber: order.orderNumber,
    userId: order.userId,
    companyId: order.companyId ?? null,
    companyName: order.company?.name ?? null,
    items: (order.items ?? []).map(serializeOrderItem),
    status: order.status.toLowerCase(),
    deliveryAddress: order.deliveryAddress,
    deliveryDate: order.deliveryDate,
    deliveryTime: order.deliveryTime ?? null,
    subtotal: toNumberOr(order.subtotal),
    deliveryFee: toNumberOr(order.deliveryFee),
    tax: toNumberOr(order.tax),
    discount: toNumber(order.discount),
    total: toNumberOr(order.total),
    promoCode: order.promoCode ?? null,
    paymentMethod: order.paymentMethod,
    paymentStatus: order.paymentStatus.toLowerCase(),
    notes: order.notes ?? null,
    departmentCode: order.departmentCode ?? null,
    createdAt: order.createdAt,
    statusHistory: statusLogs.map((log) => ({
      status: log.status.toLowerCase(),
      timestamp: log.createdAt,
      note: log.note ?? null,
    })),
  };
}
