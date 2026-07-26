import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { EventEmitter2 } from '@nestjs/event-emitter';
import {
  CateringQuoteStatus,
  CateringRequestStatus,
  InvoiceStatus,
  InvoiceType,
  Prisma,
  UserRole,
} from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit-logs/audit.service';
import {
  AppEvents,
  CateringQuoteEvent,
  CateringRequestStatusEvent,
  InvoiceUpdatedEvent,
} from '../common/events/app-events';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeCateringRequest } from '../common/serializers/catering.serializer';
import { serializeCateringPackage } from '../common/serializers/meal.serializer';
import { serializeInvoice } from '../common/serializers/invoice.serializer';
import { decimal, round2, toNumberOr } from '../common/utils/decimal.util';
import { generateCode, generateInvoiceNumber } from '../common/utils/generators.util';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { apiToEnum } from '../common/utils/role.util';
import {
  CateringQueryDto,
  CreateCateringPackageDto,
  CreateCateringRequestDto,
  CreateQuoteDto,
  JoinCateringRequestDto,
  UpdateCateringPackageDto,
  UpdateCateringStatusDto,
} from './dto/catering.dto';

const REQUEST_INCLUDE = {
  company: { select: { name: true } },
  package: { select: { name: true } },
} satisfies Prisma.CateringRequestInclude;

@Injectable()
export class CateringService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
    private readonly events: EventEmitter2,
    private readonly audit: AuditService,
  ) {}

  // ── Packages ────────────────────────────────────────────────────────────────

  async listPackages() {
    const packages = await this.prisma.cateringPackage.findMany({
      where: { isAvailable: true, deletedAt: null },
      orderBy: { pricePerPerson: 'asc' },
    });
    return packages.map(serializeCateringPackage);
  }

  async adminListPackages() {
    const packages = await this.prisma.cateringPackage.findMany({
      where: { deletedAt: null },
      orderBy: { createdAt: 'desc' },
    });
    return packages.map(serializeCateringPackage);
  }

  async createPackage(dto: CreateCateringPackageDto) {
    const pkg = await this.prisma.cateringPackage.create({
      data: {
        name: dto.name,
        description: dto.description,
        pricePerPerson: decimal(dto.pricePerPerson),
        minGuests: dto.minGuests,
        maxGuests: dto.maxGuests,
        includedItems: dto.includedItems ?? [],
        imageUrl: dto.imageUrl,
        suitableEventTypes: dto.suitableEventTypes ?? [],
        serviceTypes: dto.serviceTypes ?? [],
        dietaryOptions: dto.dietaryOptions ?? [],
        isAvailable: dto.isAvailable ?? true,
      },
    });
    return serializeCateringPackage(pkg);
  }

  async updatePackage(id: string, dto: UpdateCateringPackageDto) {
    await this.assertPackage(id);
    const pkg = await this.prisma.cateringPackage.update({
      where: { id },
      data: {
        ...dto,
        pricePerPerson: dto.pricePerPerson !== undefined ? decimal(dto.pricePerPerson) : undefined,
      },
    });
    return serializeCateringPackage(pkg);
  }

  async removePackage(id: string) {
    await this.assertPackage(id);
    await this.prisma.cateringPackage.update({
      where: { id },
      data: { deletedAt: new Date(), isAvailable: false },
    });
    return { message: 'Catering package removed' };
  }

  // ── Requests ────────────────────────────────────────────────────────────────

  async createRequest(user: AuthenticatedUser, dto: CreateCateringRequestDto) {
    const joinCode = `EVT-${generateCode(6)}`;
    const request = await this.prisma.cateringRequest.create({
      data: {
        userId: user.id,
        companyId: user.companyId,
        contactPerson: dto.contactPerson,
        workEmail: dto.workEmail,
        phone: dto.phone,
        eventType: dto.eventType,
        eventDate: new Date(dto.eventDate),
        eventTime: dto.eventTime,
        eventLocation: dto.eventLocation,
        numberOfGuests: dto.numberOfGuests,
        packageId: dto.packageId,
        dietaryRestrictions: dto.dietaryRestrictions ?? [],
        serviceType: dto.serviceType,
        budgetRange: dto.budgetRange,
        specialRequests: dto.specialRequests,
        status: CateringRequestStatus.PENDING,
        joinCode,
      },
      include: REQUEST_INCLUDE,
    });

    this.emitStatus(request, 'pending');
    return serializeCateringRequest(request);
  }

  async listForCompany(user: AuthenticatedUser, query: CateringQueryDto) {
    const where: Prisma.CateringRequestWhereInput = {
      deletedAt: null,
      ...(user.companyId ? { companyId: user.companyId } : { userId: user.id }),
      ...(query.status ? { status: apiToEnum(query.status) as CateringRequestStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async listMine(user: AuthenticatedUser, query: CateringQueryDto) {
    const where: Prisma.CateringRequestWhereInput = {
      deletedAt: null,
      OR: [
        { userId: user.id },
        { participants: { some: { userId: user.id } } },
      ],
      ...(query.status ? { status: apiToEnum(query.status) as CateringRequestStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async joinRequest(user: AuthenticatedUser, dto: JoinCateringRequestDto) {
    const code = dto.joinCode.trim().toUpperCase();
    const request = await this.prisma.cateringRequest.findFirst({
      where: { joinCode: code, deletedAt: null },
      include: REQUEST_INCLUDE,
    });
    if (!request) {
      throw new NotFoundException('Event request not found');
    }

    if (request.userId !== user.id) {
      const existing = await this.prisma.cateringRequestParticipant.findUnique({
        where: {
          cateringRequestId_userId: {
            cateringRequestId: request.id,
            userId: user.id,
          },
        },
      });

      if (!existing) {
        await this.prisma.cateringRequestParticipant.create({
          data: {
            cateringRequestId: request.id,
            userId: user.id,
          },
        });
      }
    }

    return serializeCateringRequest(request);
  }

  async adminList(query: CateringQueryDto) {
    const where: Prisma.CateringRequestWhereInput = {
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as CateringRequestStatus } : {}),
      ...(query.search
        ? {
            OR: [
              { contactPerson: { contains: query.search, mode: 'insensitive' } },
              { eventType: { contains: query.search, mode: 'insensitive' } },
            ],
          }
        : {}),
    };
    return this.paginate(where, query);
  }

  async getOne(user: AuthenticatedUser, id: string) {
    const request = await this.load(id);
    await this.assertCanView(user, request);
    return serializeCateringRequest(request);
  }

  async createQuote(admin: AuthenticatedUser, id: string, dto: CreateQuoteDto) {
    const request = await this.load(id);

    await this.prisma.$transaction([
      this.prisma.cateringQuote.create({
        data: {
          cateringRequestId: id,
          amount: decimal(dto.amount),
          currency: dto.currency ?? 'USD',
          notes: dto.notes,
          lineItems: (dto.lineItems ?? undefined) as Prisma.InputJsonValue | undefined,
          validUntil: dto.validUntil ? new Date(dto.validUntil) : undefined,
          status: CateringQuoteStatus.SENT,
          createdById: admin.id,
        },
      }),
      this.prisma.cateringRequest.update({
        where: { id },
        data: {
          status: CateringRequestStatus.QUOTED,
          quotedPrice: decimal(dto.amount),
          respondedAt: new Date(),
        },
      }),
    ]);

    await this.audit.log({
      actorId: admin.id,
      actorRole: admin.role,
      action: 'CATERING_QUOTE',
      entityType: 'CateringRequest',
      entityId: id,
      companyId: request.companyId,
      description: `Quoted $${dto.amount.toFixed(2)}`,
    });

    const updated = await this.load(id);
    const serialized = serializeCateringRequest(updated);
    this.events.emit(AppEvents.CATERING_QUOTE_CREATED, {
      cateringRequestId: id,
      userId: updated.userId,
      companyId: updated.companyId,
      amount: dto.amount,
      request: serialized,
    } satisfies CateringQuoteEvent);
    return serialized;
  }

  async acceptQuote(user: AuthenticatedUser, id: string) {
    const request = await this.load(id);
    await this.assertCanView(user, request);
    if (request.status !== CateringRequestStatus.QUOTED) {
      throw new BadRequestException('There is no pending quote to accept');
    }

    const quote = await this.prisma.cateringQuote.findFirst({
      where: { cateringRequestId: id, status: CateringQuoteStatus.SENT },
      orderBy: { createdAt: 'desc' },
    });
    if (!quote) throw new BadRequestException('No active quote found');

    await this.prisma.$transaction([
      this.prisma.cateringQuote.update({
        where: { id: quote.id },
        data: { status: CateringQuoteStatus.ACCEPTED },
      }),
      this.prisma.cateringRequest.update({
        where: { id },
        data: { status: CateringRequestStatus.ACCEPTED, respondedAt: new Date() },
      }),
    ]);

    const updated = await this.load(id);
    const serialized = serializeCateringRequest(updated);
    this.emitStatus(updated, 'accepted');

    // Generate a catering invoice for company-backed requests.
    if (updated.companyId) {
      await this.generateCateringInvoice(updated.companyId, updated.id, updated.eventType, toNumberOr(quote.amount));
    }
    return serialized;
  }

  async rejectQuote(user: AuthenticatedUser, id: string) {
    const request = await this.load(id);
    await this.assertCanView(user, request);
    if (request.status !== CateringRequestStatus.QUOTED) {
      throw new BadRequestException('There is no pending quote to reject');
    }

    await this.prisma.$transaction([
      this.prisma.cateringQuote.updateMany({
        where: { cateringRequestId: id, status: CateringQuoteStatus.SENT },
        data: { status: CateringQuoteStatus.REJECTED },
      }),
      this.prisma.cateringRequest.update({
        where: { id },
        data: { status: CateringRequestStatus.REJECTED, respondedAt: new Date() },
      }),
    ]);

    const updated = await this.load(id);
    this.emitStatus(updated, 'rejected');
    return serializeCateringRequest(updated);
  }

  async adminUpdateStatus(admin: AuthenticatedUser, id: string, dto: UpdateCateringStatusDto) {
    await this.load(id);
    const updated = await this.prisma.cateringRequest.update({
      where: { id },
      data: {
        status: apiToEnum(dto.status) as CateringRequestStatus,
        adminNotes: dto.adminNotes,
        respondedAt: new Date(),
      },
      include: REQUEST_INCLUDE,
    });

    await this.audit.log({
      actorId: admin.id,
      actorRole: admin.role,
      action: 'CATERING_STATUS_CHANGE',
      entityType: 'CateringRequest',
      entityId: id,
      companyId: updated.companyId,
      description: `Status -> ${dto.status}`,
    });

    this.emitStatus(updated, dto.status);
    return serializeCateringRequest(updated);
  }

  // ── internals ────────────────────────────────────────────────────────────────

  private async generateCateringInvoice(
    companyId: string,
    cateringRequestId: string,
    eventType: string,
    amount: number,
  ): Promise<void> {
    // Idempotent: a catering request can only have one invoice (unique FK).
    const existing = await this.prisma.invoice.findUnique({
      where: { cateringRequestId },
      select: { id: true },
    });
    if (existing) return;

    const taxRate = this.config.get<number>('business.taxRate', 0.08);
    const dueDays = this.config.get<number>('business.invoiceDueDays', 15);
    const subtotal = round2(amount);
    const tax = round2(subtotal * taxRate);
    const total = round2(subtotal + tax);
    const dueDate = new Date(Date.now() + dueDays * 86400000);

    const invoice = await this.prisma.invoice.create({
      data: {
        invoiceNumber: generateInvoiceNumber(),
        companyId,
        cateringRequestId,
        type: InvoiceType.CATERING,
        subtotal: decimal(subtotal),
        tax: decimal(tax),
        total: decimal(total),
        status: InvoiceStatus.PENDING,
        dueDate,
        items: {
          create: {
            description: `Catering — ${eventType}`,
            quantity: 1,
            unitPrice: decimal(subtotal),
            total: decimal(subtotal),
          },
        },
      },
      include: { items: true, company: { select: { name: true } } },
    });

    this.events.emit(AppEvents.INVOICE_UPDATED, {
      invoiceId: invoice.id,
      companyId,
      status: invoice.status.toLowerCase(),
      invoice: serializeInvoice(invoice),
    } satisfies InvoiceUpdatedEvent);
  }

  private emitStatus(
    request: Prisma.CateringRequestGetPayload<{ include: typeof REQUEST_INCLUDE }>,
    status: string,
  ): void {
    this.events.emit(AppEvents.CATERING_REQUEST_STATUS_CHANGED, {
      cateringRequestId: request.id,
      userId: request.userId,
      companyId: request.companyId,
      status,
      request: serializeCateringRequest(request),
    } satisfies CateringRequestStatusEvent);
  }

  private async paginate(where: Prisma.CateringRequestWhereInput, query: CateringQueryDto) {
    const { page, limit, skip, take } = resolvePagination(query);
    const [rows, total] = await this.prisma.$transaction([
      this.prisma.cateringRequest.findMany({
        where,
        include: REQUEST_INCLUDE,
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.cateringRequest.count({ where }),
    ]);
    return buildPaginatedResult(rows.map(serializeCateringRequest), total, page, limit);
  }

  private async load(id: string) {
    const request = await this.prisma.cateringRequest.findFirst({
      where: { id, deletedAt: null },
      include: REQUEST_INCLUDE,
    });
    if (!request) throw new NotFoundException('Catering request not found');
    return request;
  }

  private async assertCanView(
    user: AuthenticatedUser,
    request: { id: string; userId: string; companyId: string | null },
  ): Promise<void> {
    if (user.role === UserRole.PLATTER_ADMIN) return;
    if (request.userId === user.id) return;
    if (
      user.role === UserRole.COMPANY_ADMIN &&
      request.companyId &&
      request.companyId === user.companyId
    ) {
      return;
    }
    const isParticipant = await this.prisma.cateringRequestParticipant.findFirst({
      where: { cateringRequestId: request.id, userId: user.id },
    });
    if (isParticipant) return;

    throw new ForbiddenException('You do not have access to this catering request');
  }

  private async assertPackage(id: string): Promise<void> {
    const pkg = await this.prisma.cateringPackage.findFirst({
      where: { id, deletedAt: null },
      select: { id: true },
    });
    if (!pkg) throw new NotFoundException('Catering package not found');
  }
}
