import { BadRequestException, ForbiddenException, Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { InvoiceStatus, PaymentStatus, Prisma, UserRole } from '@prisma/client';
import { createHmac, randomBytes, timingSafeEqual } from 'crypto';
import { PrismaService } from '../prisma/prisma.service';
import { AppEvents, InvoiceUpdatedEvent, PaymentUpdatedEvent } from '../common/events/app-events';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeInvoice } from '../common/serializers/invoice.serializer';
import { serializePayment } from '../common/serializers/payment.serializer';
import { decimal } from '../common/utils/decimal.util';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { apiToEnum } from '../common/utils/role.util';
import { CreatePaymentIntentDto, PaymentQueryDto, PaymentWebhookDto } from './dto/payment.dto';

@Injectable()
export class PaymentsService {
  private readonly logger = new Logger(PaymentsService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
    private readonly events: EventEmitter2,
  ) {}

  /**
   * Create a payment intent. In production this would call the payment provider
   * (e.g. Stripe) and return its client secret; here we create a PENDING record
   * with a mock intent id so the Flutter flow works end-to-end.
   */
  async createIntent(user: AuthenticatedUser, dto: CreatePaymentIntentDto) {
    const intentId = `pi_mock_${randomBytes(12).toString('hex')}`;
    const payment = await this.prisma.payment.create({
      data: {
        userId: user.id,
        companyId: user.companyId,
        orderId: dto.orderId,
        invoiceId: dto.invoiceId,
        amount: decimal(dto.amount),
        currency: dto.currency ?? this.config.get<string>('payment.currency', 'USD'),
        method: dto.method ?? 'card',
        status: PaymentStatus.PENDING,
        provider: 'mock',
        providerIntentId: intentId,
      },
    });

    this.emitPayment(payment);
    return {
      payment: serializePayment(payment),
      clientSecret: `${intentId}_secret_${randomBytes(8).toString('hex')}`,
      providerIntentId: intentId,
    };
  }

  /**
   * Provider webhook. Validates the signature, then reconciles the payment and
   * any linked invoice. The signature check is an HMAC-SHA256 placeholder — wire
   * the real provider's verification here.
   */
  async handleWebhook(signature: string | undefined, rawBody: string, dto: PaymentWebhookDto) {
    this.verifySignature(signature, rawBody);

    const payment = await this.prisma.payment.findUnique({
      where: { providerIntentId: dto.intentId },
    });
    if (!payment) {
      this.logger.warn(`Webhook for unknown intent ${dto.intentId}`);
      return { received: true };
    }

    const status = this.mapWebhookType(dto.type);
    const updated = await this.prisma.payment.update({
      where: { id: payment.id },
      data: {
        status,
        providerReference: dto.reference,
        failureReason: dto.failureReason,
      },
    });
    this.emitPayment(updated);

    // Reconcile the linked invoice on success.
    if (status === PaymentStatus.SUCCEEDED && updated.invoiceId) {
      const invoice = await this.prisma.invoice.update({
        where: { id: updated.invoiceId },
        data: { status: InvoiceStatus.PAID, paidAt: new Date(), paymentReference: dto.reference },
        include: { items: true, company: { select: { name: true } } },
      });
      this.events.emit(AppEvents.INVOICE_UPDATED, {
        invoiceId: invoice.id,
        companyId: invoice.companyId,
        status: invoice.status.toLowerCase(),
        invoice: serializeInvoice(invoice),
      } satisfies InvoiceUpdatedEvent);
    }

    return { received: true };
  }

  async listMine(user: AuthenticatedUser, query: PaymentQueryDto) {
    const where: Prisma.PaymentWhereInput = {
      userId: user.id,
      ...(query.status ? { status: apiToEnum(query.status) as PaymentStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async listForCompany(user: AuthenticatedUser, query: PaymentQueryDto) {
    if (!user.companyId) throw new ForbiddenException('You are not associated with a company');
    const where: Prisma.PaymentWhereInput = {
      companyId: user.companyId,
      ...(query.status ? { status: apiToEnum(query.status) as PaymentStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async adminList(query: PaymentQueryDto) {
    const where: Prisma.PaymentWhereInput = {
      ...(query.status ? { status: apiToEnum(query.status) as PaymentStatus } : {}),
    };
    return this.paginate(where, query);
  }

  // ── internals ────────────────────────────────────────────────────────────────

  private verifySignature(signature: string | undefined, rawBody: string): void {
    const secret = this.config.get<string>('payment.webhookSecret', '');
    // Dev convenience: skip when no secret configured.
    if (!secret) return;
    if (!signature) throw new BadRequestException('Missing webhook signature');

    const expected = createHmac('sha256', secret).update(rawBody).digest('hex');
    const a = Buffer.from(expected);
    const b = Buffer.from(signature);
    if (a.length !== b.length || !timingSafeEqual(a, b)) {
      throw new BadRequestException('Invalid webhook signature');
    }
  }

  private mapWebhookType(type: string): PaymentStatus {
    if (type.includes('succeeded')) return PaymentStatus.SUCCEEDED;
    if (type.includes('failed')) return PaymentStatus.FAILED;
    if (type.includes('refund')) return PaymentStatus.REFUNDED;
    return PaymentStatus.PENDING;
  }

  private emitPayment(payment: Prisma.PaymentGetPayload<object>): void {
    this.events.emit(AppEvents.PAYMENT_UPDATED, {
      paymentId: payment.id,
      userId: payment.userId,
      companyId: payment.companyId,
      status: payment.status.toLowerCase(),
      payment: serializePayment(payment),
    } satisfies PaymentUpdatedEvent);
  }

  private async paginate(where: Prisma.PaymentWhereInput, query: PaymentQueryDto) {
    const { page, limit, skip, take } = resolvePagination(query);
    const [rows, total] = await this.prisma.$transaction([
      this.prisma.payment.findMany({ where, orderBy: { createdAt: 'desc' }, skip, take }),
      this.prisma.payment.count({ where }),
    ]);
    return buildPaginatedResult(rows.map(serializePayment), total, page, limit);
  }
}
