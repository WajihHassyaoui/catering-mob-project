import { Injectable } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import {
  AppEvents,
  CateringQuoteEvent,
  CateringRequestStatusEvent,
  CompanyApprovalEvent,
  GroupOrderEvent,
  InvoiceUpdatedEvent,
  NotificationCreatedEvent,
  OrderStatusChangedEvent,
  PaymentUpdatedEvent,
} from '../common/events/app-events';
import { RealtimeService } from './realtime.service';

/**
 * Translates domain events into Socket.IO emissions. This is the single place
 * that knows the socket event names and target rooms.
 */
@Injectable()
export class RealtimeListener {
  constructor(private readonly realtime: RealtimeService) {}

  @OnEvent(AppEvents.ORDER_STATUS_CHANGED)
  onOrderStatusChanged(e: OrderStatusChangedEvent): void {
    const payload = { orderId: e.orderId, status: e.status, order: e.order };
    this.realtime.emitToOrder(e.orderId, 'order.status.updated', payload);
    this.realtime.emitToUser(e.userId, 'order.status.updated', payload);
    if (e.companyId) this.realtime.emitToCompany(e.companyId, 'order.status.updated', payload);
    this.realtime.emitToAdmin('order.status.updated', payload);
  }

  @OnEvent(AppEvents.GROUP_ORDER_UPDATED)
  onGroupOrderUpdated(e: GroupOrderEvent): void {
    this.broadcastGroupOrder(e, 'group-order.updated');
  }

  @OnEvent(AppEvents.GROUP_ORDER_PARTICIPANT_JOINED)
  onParticipantJoined(e: GroupOrderEvent): void {
    this.broadcastGroupOrder(e, 'group-order.participant.joined', {
      participantUserId: e.participantUserId,
      participantName: e.participantName,
    });
  }

  @OnEvent(AppEvents.GROUP_ORDER_ITEM_ADDED)
  onItemAdded(e: GroupOrderEvent): void {
    this.broadcastGroupOrder(e, 'group-order.item.added', {
      participantUserId: e.participantUserId,
    });
  }

  @OnEvent(AppEvents.GROUP_ORDER_CLOSED)
  onGroupOrderClosed(e: GroupOrderEvent): void {
    this.broadcastGroupOrder(e, 'group-order.closed');
  }

  @OnEvent(AppEvents.CATERING_QUOTE_CREATED)
  onCateringQuote(e: CateringQuoteEvent): void {
    const payload = { cateringRequestId: e.cateringRequestId, amount: e.amount, request: e.request };
    this.realtime.emitToUser(e.userId, 'catering.quote.updated', payload);
    if (e.companyId) this.realtime.emitToCompany(e.companyId, 'catering.quote.updated', payload);
    this.realtime.emitToAdmin('catering.quote.updated', payload);
  }

  @OnEvent(AppEvents.CATERING_REQUEST_STATUS_CHANGED)
  onCateringStatus(e: CateringRequestStatusEvent): void {
    const payload = { cateringRequestId: e.cateringRequestId, status: e.status, request: e.request };
    this.realtime.emitToUser(e.userId, 'catering.request.updated', payload);
    if (e.companyId) this.realtime.emitToCompany(e.companyId, 'catering.request.updated', payload);
    this.realtime.emitToAdmin('catering.request.updated', payload);
  }

  @OnEvent(AppEvents.COMPANY_APPROVAL_CHANGED)
  onCompanyApproval(e: CompanyApprovalEvent): void {
    const payload = { companyId: e.companyId, status: e.status, company: e.company };
    this.realtime.emitToUser(e.adminUserId, 'company.approval.updated', payload);
    this.realtime.emitToCompany(e.companyId, 'company.approval.updated', payload);
    this.realtime.emitToAdmin('company.approval.updated', payload);
  }

  @OnEvent(AppEvents.INVOICE_UPDATED)
  onInvoiceUpdated(e: InvoiceUpdatedEvent): void {
    const payload = { invoiceId: e.invoiceId, status: e.status, invoice: e.invoice };
    if (e.companyId) this.realtime.emitToCompany(e.companyId, 'invoice.updated', payload);
    this.realtime.emitToAdmin('invoice.updated', payload);
  }

  @OnEvent(AppEvents.PAYMENT_UPDATED)
  onPaymentUpdated(e: PaymentUpdatedEvent): void {
    const payload = { paymentId: e.paymentId, status: e.status, payment: e.payment };
    if (e.userId) this.realtime.emitToUser(e.userId, 'payment.updated', payload);
    if (e.companyId) this.realtime.emitToCompany(e.companyId, 'payment.updated', payload);
    this.realtime.emitToAdmin('payment.updated', payload);
  }

  @OnEvent(AppEvents.NOTIFICATION_CREATED)
  onNotificationCreated(e: NotificationCreatedEvent): void {
    this.realtime.emitToUser(e.userId, 'notification.created', e.notification);
  }

  private broadcastGroupOrder(
    e: GroupOrderEvent,
    event: string,
    extra: Record<string, unknown> = {},
  ): void {
    const payload = { groupOrderId: e.groupOrderId, groupOrder: e.groupOrder, ...extra };
    this.realtime.emitToGroupOrder(e.groupOrderId, event, payload);
    if (e.companyId) this.realtime.emitToCompany(e.companyId, event, payload);
    this.realtime.emitToAdmin('dashboard.event', { type: event, ...payload });
  }
}
