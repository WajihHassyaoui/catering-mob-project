import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { OrderStatus, Prisma, UserRole } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit-logs/audit.service';
import { AppEvents, OrderStatusChangedEvent } from '../common/events/app-events';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeOrder } from '../common/serializers/order.serializer';
import { decimal, round2, toNumberOr } from '../common/utils/decimal.util';
import { generateOrderNumber } from '../common/utils/generators.util';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { apiToEnum } from '../common/utils/role.util';
import { CreateOrderDto, OrderQueryDto, UpdateOrderStatusDto } from './dto/order.dto';

const ORDER_INCLUDE = {
  items: true,
  company: { select: { name: true } },
  statusLogs: true,
} satisfies Prisma.OrderInclude;

@Injectable()
export class OrdersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService,
    private readonly events: EventEmitter2,
    private readonly audit: AuditService,
  ) {}

  async create(user: AuthenticatedUser, dto: CreateOrderDto) {
    if (!dto.addressId && !dto.deliveryAddress) {
      throw new BadRequestException('Provide either addressId or deliveryAddress');
    }

    // Resolve a delivery address snapshot.
    let deliveryAddress = dto.deliveryAddress ?? '';
    if (dto.addressId) {
      const address = await this.prisma.address.findFirst({
        where: { id: dto.addressId, userId: user.id },
      });
      if (!address) throw new BadRequestException('Address not found');
      deliveryAddress = `${address.street}, ${address.city}, ${address.state} ${address.zip}`;
    }

    // Load meals & snapshot price/name/image.
    const mealIds = [...new Set(dto.items.map((i) => i.mealId))];
    const meals = await this.prisma.meal.findMany({
      where: { id: { in: mealIds }, deletedAt: null },
    });
    const mealMap = new Map(meals.map((m) => [m.id, m]));

    const lineItems = dto.items.map((item) => {
      const meal = mealMap.get(item.mealId);
      if (!meal) throw new BadRequestException(`Meal ${item.mealId} not found`);
      if (!meal.isAvailable) throw new BadRequestException(`"${meal.name}" is currently unavailable`);
      return {
        mealId: meal.id,
        mealName: meal.name,
        mealImageUrl: meal.imageUrl,
        unitPrice: meal.price,
        quantity: item.quantity,
        notes: item.notes,
        lineTotal: toNumberOr(meal.price) * item.quantity,
      };
    });

    const subtotal = round2(lineItems.reduce((sum, li) => sum + li.lineTotal, 0));
    const deliveryFee = this.config.get<number>('business.deliveryFee', 4.99);
    const taxRate = this.config.get<number>('business.taxRate', 0.08);
    const tax = round2(subtotal * taxRate);
    const total = round2(subtotal + deliveryFee + tax);

    await this.enforceSpendingLimit(user, total);

    const orderId = await this.prisma.$transaction(async (tx) => {
      const order = await tx.order.create({
        data: {
          orderNumber: generateOrderNumber(),
          userId: user.id,
          companyId: user.companyId,
          status: OrderStatus.PENDING,
          addressId: dto.addressId,
          deliveryAddress,
          deliveryDate: new Date(dto.deliveryDate),
          deliveryTime: dto.deliveryTime,
          subtotal: decimal(subtotal),
          deliveryFee: decimal(deliveryFee),
          tax: decimal(tax),
          total: decimal(total),
          paymentMethod: dto.paymentMethod ?? 'invoice',
          promoCode: dto.promoCode,
          notes: dto.notes,
          departmentCode: dto.departmentCode,
          items: {
            create: lineItems.map((li) => ({
              mealId: li.mealId,
              mealName: li.mealName,
              mealImageUrl: li.mealImageUrl,
              unitPrice: li.unitPrice,
              quantity: li.quantity,
              notes: li.notes,
            })),
          },
          statusLogs: {
            create: { status: OrderStatus.PENDING, note: 'Order placed', changedById: user.id },
          },
        },
      });
      return order.id;
    });

    const order = await this.loadOrder(orderId);
    this.emitStatus(order, 'pending', 'Order placed');
    return serializeOrder(order);
  }

  async listMine(user: AuthenticatedUser, query: OrderQueryDto) {
    const where: Prisma.OrderWhereInput = {
      userId: user.id,
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as OrderStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async listForCompany(user: AuthenticatedUser, query: OrderQueryDto) {
    if (!user.companyId) throw new ForbiddenException('You are not associated with a company');
    const where: Prisma.OrderWhereInput = {
      companyId: user.companyId,
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as OrderStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async adminList(query: OrderQueryDto) {
    const where: Prisma.OrderWhereInput = {
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as OrderStatus } : {}),
      ...(query.companyId ? { companyId: query.companyId } : {}),
      ...(query.search ? { orderNumber: { contains: query.search, mode: 'insensitive' } } : {}),
    };
    return this.paginate(where, query);
  }

  async getOne(user: AuthenticatedUser, id: string) {
    const order = await this.loadOrder(id);
    this.assertCanView(user, order);
    return serializeOrder(order);
  }

  async cancel(user: AuthenticatedUser, id: string) {
    const order = await this.prisma.order.findFirst({ where: { id, deletedAt: null } });
    if (!order) throw new NotFoundException('Order not found');
    if (order.userId !== user.id && user.role !== UserRole.PLATTER_ADMIN) {
      throw new ForbiddenException('You can only cancel your own orders');
    }
    const cancellable: OrderStatus[] = [OrderStatus.PENDING, OrderStatus.CONFIRMED];
    if (!cancellable.includes(order.status)) {
      throw new BadRequestException(`Cannot cancel an order that is ${order.status.toLowerCase()}`);
    }
    return this.applyStatus(user, id, OrderStatus.CANCELLED, 'Order cancelled by user');
  }

  async adminUpdateStatus(admin: AuthenticatedUser, id: string, dto: UpdateOrderStatusDto) {
    const exists = await this.prisma.order.findFirst({
      where: { id, deletedAt: null },
      select: { id: true },
    });
    if (!exists) throw new NotFoundException('Order not found');
    return this.applyStatus(admin, id, apiToEnum(dto.status) as OrderStatus, dto.note);
  }

  // ── internals ────────────────────────────────────────────────────────────────

  private async applyStatus(
    actor: AuthenticatedUser,
    id: string,
    status: OrderStatus,
    note?: string,
  ) {
    await this.prisma.$transaction([
      this.prisma.order.update({ where: { id }, data: { status } }),
      this.prisma.orderStatusLog.create({
        data: { orderId: id, status, note, changedById: actor.id },
      }),
    ]);

    await this.audit.log({
      actorId: actor.id,
      actorRole: actor.role,
      action: 'ORDER_STATUS_CHANGE',
      entityType: 'Order',
      entityId: id,
      description: `Status -> ${status.toLowerCase()}`,
    });

    const order = await this.loadOrder(id);
    this.emitStatus(order, status.toLowerCase(), note);
    return serializeOrder(order);
  }

  private emitStatus(
    order: Prisma.OrderGetPayload<{ include: typeof ORDER_INCLUDE }>,
    status: string,
    note?: string | null,
  ): void {
    this.events.emit(AppEvents.ORDER_STATUS_CHANGED, {
      orderId: order.id,
      orderNumber: order.orderNumber,
      userId: order.userId,
      companyId: order.companyId,
      status,
      note,
      order: serializeOrder(order),
    } satisfies OrderStatusChangedEvent);
  }

  private async paginate(where: Prisma.OrderWhereInput, query: OrderQueryDto) {
    const { page, limit, skip, take } = resolvePagination(query);
    const [orders, total] = await this.prisma.$transaction([
      this.prisma.order.findMany({
        where,
        include: ORDER_INCLUDE,
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.order.count({ where }),
    ]);
    return buildPaginatedResult(orders.map(serializeOrder), total, page, limit);
  }

  private async loadOrder(id: string) {
    const order = await this.prisma.order.findFirst({
      where: { id, deletedAt: null },
      include: ORDER_INCLUDE,
    });
    if (!order) throw new NotFoundException('Order not found');
    return order;
  }

  private assertCanView(
    user: AuthenticatedUser,
    order: { userId: string; companyId: string | null },
  ): void {
    if (user.role === UserRole.PLATTER_ADMIN) return;
    if (order.userId === user.id) return;
    if (
      user.role === UserRole.COMPANY_ADMIN &&
      order.companyId &&
      order.companyId === user.companyId
    ) {
      return;
    }
    throw new ForbiddenException('You do not have access to this order');
  }

  /** Enforce a member's daily spending limit (sum of today's non-cancelled orders). */
  private async enforceSpendingLimit(user: AuthenticatedUser, orderTotal: number): Promise<void> {
    if (!user.companyId) return;
    const member = await this.prisma.companyMember.findUnique({
      where: { companyId_userId: { companyId: user.companyId, userId: user.id } },
      select: { spendingLimit: true },
    });
    const limit = toNumberOr(member?.spendingLimit, 0);
    if (limit <= 0) return;

    const startOfDay = new Date();
    startOfDay.setUTCHours(0, 0, 0, 0);
    const todays = await this.prisma.order.aggregate({
      where: {
        userId: user.id,
        companyId: user.companyId,
        createdAt: { gte: startOfDay },
        status: { not: OrderStatus.CANCELLED },
      },
      _sum: { total: true },
    });
    const spentToday = toNumberOr(todays._sum.total, 0);
    if (spentToday + orderTotal > limit) {
      throw new ForbiddenException(
        `This order exceeds your daily spending limit of $${limit.toFixed(2)}`,
      );
    }
  }
}
