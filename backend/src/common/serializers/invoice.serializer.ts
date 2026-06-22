import { Prisma } from '@prisma/client';
import { toNumberOr } from '../utils/decimal.util';

type InvoiceWithRelations = Prisma.InvoiceGetPayload<{
  include: { items: true; company: { select: { name: true } } };
}>;

const INVOICE_TYPE_MAP: Record<string, string> = {
  ORDER: 'order',
  GROUP_ORDER: 'group_order',
  CATERING: 'catering',
  MEAL_PREP: 'meal_prep',
  MANUAL: 'manual',
};

export function serializeInvoice(invoice: InvoiceWithRelations) {
  return {
    id: invoice.id,
    invoiceNumber: invoice.invoiceNumber,
    companyId: invoice.companyId ?? null,
    companyName: invoice.company?.name ?? null,
    orderId: invoice.orderId ?? null,
    groupOrderId: invoice.groupOrderId ?? null,
    cateringRequestId: invoice.cateringRequestId ?? null,
    invoiceType: INVOICE_TYPE_MAP[invoice.type] ?? invoice.type.toLowerCase(),
    lineItems: (invoice.items ?? []).map((item) => ({
      description: item.description,
      quantity: item.quantity,
      unitPrice: toNumberOr(item.unitPrice),
      total: toNumberOr(item.total),
    })),
    subtotal: toNumberOr(invoice.subtotal),
    tax: toNumberOr(invoice.tax),
    total: toNumberOr(invoice.total),
    status: invoice.status.toLowerCase(),
    issuedAt: invoice.issuedAt,
    dueDate: invoice.dueDate,
    paidAt: invoice.paidAt,
    paymentReference: invoice.paymentReference ?? null,
    notes: invoice.notes ?? null,
  };
}
