import { Injectable } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { NotificationType } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import {
  AppEvents,
  CateringQuoteEvent,
  CateringRequestStatusEvent,
  CompanyApprovalEvent,
  InvoiceUpdatedEvent,
  OrderStatusChangedEvent,
  PaymentUpdatedEvent,
} from '../common/events/app-events';
import { NotificationsService } from './notifications.service';

/**
 * Persists user-facing notifications in response to domain events. Each created
 * notification re-emits NOTIFICATION_CREATED, which RealtimeListener pushes to
 * the user's socket — keeping persistence and delivery decoupled.
 */
@Injectable()
export class NotificationsListener {
  constructor(
    private readonly notifications: NotificationsService,
    private readonly prisma: PrismaService,
  ) {}

  @OnEvent(AppEvents.ORDER_STATUS_CHANGED)
  async onOrderStatus(e: OrderStatusChangedEvent): Promise<void> {
    await this.notifications.create({
      userId: e.userId,
      type: NotificationType.ORDER_UPDATE,
      title: 'Order update',
      body: `Order ${e.orderNumber} is now ${e.status.replace(/_/g, ' ')}.`,
      referenceId: e.orderId,
    });
  }

  @OnEvent(AppEvents.CATERING_QUOTE_CREATED)
  async onCateringQuote(e: CateringQuoteEvent): Promise<void> {
    await this.notifications.create({
      userId: e.userId,
      type: NotificationType.CATERING_QUOTE,
      title: 'Catering quote ready',
      body: `You have received a quote of $${e.amount.toFixed(2)} for your catering request.`,
      referenceId: e.cateringRequestId,
    });
  }

  @OnEvent(AppEvents.CATERING_REQUEST_STATUS_CHANGED)
  async onCateringStatus(e: CateringRequestStatusEvent): Promise<void> {
    await this.notifications.create({
      userId: e.userId,
      type: NotificationType.CATERING_QUOTE,
      title: 'Catering request update',
      body: `Your catering request is now ${e.status.replace(/_/g, ' ')}.`,
      referenceId: e.cateringRequestId,
    });
  }

  @OnEvent(AppEvents.COMPANY_APPROVAL_CHANGED)
  async onCompanyApproval(e: CompanyApprovalEvent): Promise<void> {
    await this.notifications.create({
      userId: e.adminUserId,
      type: NotificationType.COMPANY_APPROVAL,
      title: 'Company status update',
      body: `Your company has been ${e.status}.`,
      referenceId: e.companyId,
    });
  }

  @OnEvent(AppEvents.INVOICE_UPDATED)
  async onInvoice(e: InvoiceUpdatedEvent): Promise<void> {
    if (!e.companyId) return;
    const company = await this.prisma.company.findUnique({
      where: { id: e.companyId },
      select: { adminUserId: true },
    });
    if (!company) return;
    await this.notifications.create({
      userId: company.adminUserId,
      type: NotificationType.INVOICE_UPDATE,
      title: 'Invoice update',
      body: `An invoice is now ${e.status}.`,
      referenceId: e.invoiceId,
    });
  }

  @OnEvent(AppEvents.PAYMENT_UPDATED)
  async onPayment(e: PaymentUpdatedEvent): Promise<void> {
    const userId =
      e.userId ??
      (e.companyId
        ? (
            await this.prisma.company.findUnique({
              where: { id: e.companyId },
              select: { adminUserId: true },
            })
          )?.adminUserId
        : undefined);
    if (!userId) return;
    await this.notifications.create({
      userId,
      type: NotificationType.PAYMENT_UPDATE,
      title: 'Payment update',
      body: `A payment is now ${e.status}.`,
      referenceId: e.paymentId,
    });
  }
}
