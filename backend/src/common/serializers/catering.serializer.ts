import { CateringQuote, Prisma } from '@prisma/client';
import { toNumber, toNumberOr } from '../utils/decimal.util';

type CateringRequestWithRelations = Prisma.CateringRequestGetPayload<{
  include: {
    company: { select: { name: true } };
    package: { select: { name: true } };
  };
}>;

export function serializeCateringRequest(req: CateringRequestWithRelations) {
  return {
    id: req.id,
    companyId: req.companyId ?? null,
    companyName: req.company?.name ?? null,
    userId: req.userId,
    contactPerson: req.contactPerson,
    workEmail: req.workEmail,
    phone: req.phone,
    eventType: req.eventType,
    eventDate: req.eventDate,
    eventTime: req.eventTime,
    eventLocation: req.eventLocation,
    numberOfGuests: req.numberOfGuests,
    packageId: req.packageId ?? null,
    packageName: req.package?.name ?? null,
    dietaryRestrictions: req.dietaryRestrictions ?? [],
    serviceType: req.serviceType,
    budgetRange: req.budgetRange,
    specialRequests: req.specialRequests ?? null,
    joinCode: req.joinCode ?? null,
    status: req.status.toLowerCase(),
    quotedPrice: toNumber(req.quotedPrice),
    adminNotes: req.adminNotes ?? null,
    createdAt: req.createdAt,
    respondedAt: req.respondedAt,
  };
}

export function serializeCateringQuote(quote: CateringQuote) {
  return {
    id: quote.id,
    cateringRequestId: quote.cateringRequestId,
    amount: toNumberOr(quote.amount),
    currency: quote.currency,
    notes: quote.notes ?? null,
    lineItems: quote.lineItems ?? [],
    validUntil: quote.validUntil,
    status: quote.status.toLowerCase(),
    createdAt: quote.createdAt,
  };
}
