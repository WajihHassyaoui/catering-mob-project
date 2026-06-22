import { NotificationType } from '@prisma/client';

/**
 * Domain event names emitted via EventEmitter2. Feature services emit these and
 * stay ignorant of sockets/notifications; the RealtimeEventListener pushes the
 * matching Socket.IO events and the NotificationsEventListener persists rows.
 */
export const AppEvents = {
  ORDER_STATUS_CHANGED: 'order.status.changed',
  GROUP_ORDER_UPDATED: 'group-order.updated',
  GROUP_ORDER_PARTICIPANT_JOINED: 'group-order.participant.joined',
  GROUP_ORDER_ITEM_ADDED: 'group-order.item.added',
  GROUP_ORDER_CLOSED: 'group-order.closed',
  CATERING_QUOTE_CREATED: 'catering.quote.created',
  CATERING_REQUEST_STATUS_CHANGED: 'catering.request.status.changed',
  COMPANY_APPROVAL_CHANGED: 'company.approval.changed',
  INVOICE_UPDATED: 'invoice.updated',
  PAYMENT_UPDATED: 'payment.updated',
  NOTIFICATION_CREATED: 'notification.created',
} as const;

export interface OrderStatusChangedEvent {
  orderId: string;
  orderNumber: string;
  userId: string;
  companyId: string | null;
  status: string; // lowercase wire status
  note?: string | null;
  order: unknown; // serialized order payload for the socket
}

export interface GroupOrderEvent {
  groupOrderId: string;
  companyId: string | null;
  actorUserId?: string;
  groupOrder: unknown; // serialized group order
  // participant.joined / item.added extras
  participantUserId?: string;
  participantName?: string;
}

export interface CateringQuoteEvent {
  cateringRequestId: string;
  userId: string;
  companyId: string | null;
  amount: number;
  request: unknown;
}

export interface CateringRequestStatusEvent {
  cateringRequestId: string;
  userId: string;
  companyId: string | null;
  status: string;
  request: unknown;
}

export interface CompanyApprovalEvent {
  companyId: string;
  adminUserId: string;
  status: string;
  company: unknown;
}

export interface InvoiceUpdatedEvent {
  invoiceId: string;
  companyId: string | null;
  status: string;
  invoice: unknown;
}

export interface PaymentUpdatedEvent {
  paymentId: string;
  userId: string | null;
  companyId: string | null;
  status: string;
  payment: unknown;
}

export interface NotificationCreatedEvent {
  userId: string;
  type: NotificationType;
  notification: unknown; // serialized notification
}
