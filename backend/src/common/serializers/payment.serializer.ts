import { Payment } from '@prisma/client';
import { toNumberOr } from '../utils/decimal.util';

export function serializePayment(payment: Payment) {
  return {
    id: payment.id,
    userId: payment.userId ?? null,
    companyId: payment.companyId ?? null,
    orderId: payment.orderId ?? null,
    invoiceId: payment.invoiceId ?? null,
    amount: toNumberOr(payment.amount),
    currency: payment.currency,
    method: payment.method,
    status: payment.status.toLowerCase(),
    provider: payment.provider ?? null,
    providerReference: payment.providerReference ?? null,
    failureReason: payment.failureReason ?? null,
    createdAt: payment.createdAt,
  };
}
