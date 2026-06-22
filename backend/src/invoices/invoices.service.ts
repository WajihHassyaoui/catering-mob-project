import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { InvoiceStatus, InvoiceType, Prisma, UserRole } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit-logs/audit.service';
import { AppEvents, InvoiceUpdatedEvent } from '../common/events/app-events';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeInvoice } from '../common/serializers/invoice.serializer';
import { decimal, round2 } from '../common/utils/decimal.util';
import { generateInvoiceNumber } from '../common/utils/generators.util';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { apiToEnum } from '../common/utils/role.util';
import { CreateInvoiceDto, InvoiceQueryDto, UpdateInvoiceStatusDto } from './dto/invoice.dto';

const INVOICE_INCLUDE = {
  items: true,
  company: { select: { name: true } },
} satisfies Prisma.InvoiceInclude;

@Injectable()
export class InvoicesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
    private readonly events: EventEmitter2,
    private readonly audit: AuditService,
  ) {}

  async listForCompany(user: AuthenticatedUser, query: InvoiceQueryDto) {
    if (!user.companyId) throw new ForbiddenException('You are not associated with a company');
    const where: Prisma.InvoiceWhereInput = {
      companyId: user.companyId,
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as InvoiceStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async adminList(query: InvoiceQueryDto) {
    const where: Prisma.InvoiceWhereInput = {
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as InvoiceStatus } : {}),
      ...(query.companyId ? { companyId: query.companyId } : {}),
      ...(query.search ? { invoiceNumber: { contains: query.search, mode: 'insensitive' } } : {}),
    };
    return this.paginate(where, query);
  }

  async getOne(user: AuthenticatedUser, id: string) {
    const invoice = await this.load(id);
    if (
      user.role !== UserRole.PLATTER_ADMIN &&
      (!invoice.companyId || invoice.companyId !== user.companyId)
    ) {
      throw new ForbiddenException('You do not have access to this invoice');
    }
    return serializeInvoice(invoice);
  }

  async adminCreate(admin: AuthenticatedUser, dto: CreateInvoiceDto) {
    const company = await this.prisma.company.findFirst({
      where: { id: dto.companyId, deletedAt: null },
      select: { id: true },
    });
    if (!company) throw new NotFoundException('Company not found');

    const lineItems = dto.items.map((item) => ({
      description: item.description,
      quantity: item.quantity,
      unitPrice: item.unitPrice,
      total: round2(item.unitPrice * item.quantity),
    }));
    const subtotal = round2(lineItems.reduce((sum, li) => sum + li.total, 0));
    const taxRate = this.config.get<number>('business.taxRate', 0.08);
    const tax = round2(subtotal * taxRate);
    const total = round2(subtotal + tax);
    const dueDays = this.config.get<number>('business.invoiceDueDays', 15);
    const dueDate = dto.dueDate ? new Date(dto.dueDate) : new Date(Date.now() + dueDays * 86400000);

    const invoice = await this.prisma.invoice.create({
      data: {
        invoiceNumber: generateInvoiceNumber(),
        companyId: dto.companyId,
        type: (dto.type ? (dto.type.toUpperCase() as InvoiceType) : InvoiceType.MANUAL),
        orderId: dto.orderId,
        cateringRequestId: dto.cateringRequestId,
        subtotal: decimal(subtotal),
        tax: decimal(tax),
        total: decimal(total),
        status: InvoiceStatus.PENDING,
        dueDate,
        notes: dto.notes,
        createdById: admin.id,
        items: {
          create: lineItems.map((li) => ({
            description: li.description,
            quantity: li.quantity,
            unitPrice: decimal(li.unitPrice),
            total: decimal(li.total),
          })),
        },
      },
      include: INVOICE_INCLUDE,
    });

    await this.audit.log({
      actorId: admin.id,
      actorRole: admin.role,
      action: 'CREATE',
      entityType: 'Invoice',
      entityId: invoice.id,
      companyId: dto.companyId,
      description: `Invoice ${invoice.invoiceNumber} issued`,
    });

    this.emit(invoice);
    return serializeInvoice(invoice);
  }

  async adminUpdateStatus(admin: AuthenticatedUser, id: string, dto: UpdateInvoiceStatusDto) {
    await this.load(id);
    const status = apiToEnum(dto.status) as InvoiceStatus;
    const invoice = await this.prisma.invoice.update({
      where: { id },
      data: {
        status,
        paymentReference: dto.paymentReference,
        paidAt: status === InvoiceStatus.PAID ? new Date() : undefined,
      },
      include: INVOICE_INCLUDE,
    });

    await this.audit.log({
      actorId: admin.id,
      actorRole: admin.role,
      action: 'INVOICE_STATUS_CHANGE',
      entityType: 'Invoice',
      entityId: id,
      companyId: invoice.companyId,
      description: `Status -> ${dto.status}`,
    });

    this.emit(invoice);
    return serializeInvoice(invoice);
  }

  // ── internals ────────────────────────────────────────────────────────────────

  private emit(invoice: Prisma.InvoiceGetPayload<{ include: typeof INVOICE_INCLUDE }>): void {
    this.events.emit(AppEvents.INVOICE_UPDATED, {
      invoiceId: invoice.id,
      companyId: invoice.companyId,
      status: invoice.status.toLowerCase(),
      invoice: serializeInvoice(invoice),
    } satisfies InvoiceUpdatedEvent);
  }

  private async paginate(where: Prisma.InvoiceWhereInput, query: InvoiceQueryDto) {
    const { page, limit, skip, take } = resolvePagination(query);
    const [rows, total] = await this.prisma.$transaction([
      this.prisma.invoice.findMany({
        where,
        include: INVOICE_INCLUDE,
        orderBy: { issuedAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.invoice.count({ where }),
    ]);
    return buildPaginatedResult(rows.map(serializeInvoice), total, page, limit);
  }

  private async load(id: string) {
    const invoice = await this.prisma.invoice.findFirst({
      where: { id, deletedAt: null },
      include: INVOICE_INCLUDE,
    });
    if (!invoice) throw new NotFoundException('Invoice not found');
    return invoice;
  }
}
