import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { GroupOrderStatus, Prisma, UserRole } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit-logs/audit.service';
import { AppEvents, GroupOrderEvent } from '../common/events/app-events';
import { AuthenticatedUser } from '../common/types/authenticated-user';
import { serializeGroupOrder } from '../common/serializers/group-order.serializer';
import { decimal, round2, toNumberOr } from '../common/utils/decimal.util';
import { generateCode } from '../common/utils/generators.util';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';
import { apiToEnum } from '../common/utils/role.util';
import {
  CreateGroupOrderDto,
  GroupOrderQueryDto,
  JoinGroupOrderDto,
  SubmitGroupOrderItemsDto,
  UpdateGroupOrderStatusDto,
} from './dto/group-order.dto';

const GROUP_ORDER_INCLUDE = {
  creator: { select: { fullName: true } },
  company: { select: { name: true } },
  participants: {
    include: { user: { select: { fullName: true, avatarUrl: true } }, items: true },
  },
} satisfies Prisma.GroupOrderInclude;

type LoadedGroupOrder = Prisma.GroupOrderGetPayload<{ include: typeof GROUP_ORDER_INCLUDE }>;

@Injectable()
export class GroupOrdersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly events: EventEmitter2,
    private readonly audit: AuditService,
  ) {}

  async createForCompany(user: AuthenticatedUser, dto: CreateGroupOrderDto) {
    if (!user.companyId) throw new ForbiddenException('You are not associated with a company');

    const slug = dto.name.replace(/[^A-Za-z0-9]/g, '').slice(0, 5).toUpperCase() || 'GROUP';
    const groupOrder = await this.prisma.groupOrder.create({
      data: {
        name: dto.name,
        creatorId: user.id,
        companyId: user.companyId,
        status: GroupOrderStatus.OPEN,
        deliveryAddress: dto.deliveryAddress,
        deliveryDate: new Date(dto.deliveryDate),
        deliveryTime: dto.deliveryTime,
        orderDeadline: new Date(dto.orderDeadline),
        joinCode: `${slug}-${generateCode(5)}`,
        maxParticipants: dto.maxParticipants ?? 50,
        budgetPerPerson: dto.budgetPerPerson,
        paymentMethod: dto.paymentMethod ?? 'invoice',
        menuPackageId: dto.menuPackageId,
        menuPackageName: dto.menuPackageName,
        notes: dto.notes,
        // Creator is the first participant (unless explicitly excluded)
        participants: dto.includeCreator !== false ? { create: { userId: user.id } } : undefined,
      },
    });

    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'CREATE',
      entityType: 'GroupOrder',
      entityId: groupOrder.id,
      companyId: user.companyId,
    });

    const loaded = await this.load(groupOrder.id);
    this.emit(AppEvents.GROUP_ORDER_UPDATED, loaded);
    return serializeGroupOrder(loaded);
  }

  async listForCompany(user: AuthenticatedUser, query: GroupOrderQueryDto) {
    if (!user.companyId) throw new ForbiddenException('You are not associated with a company');
    const where: Prisma.GroupOrderWhereInput = {
      companyId: user.companyId,
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as GroupOrderStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async listMine(user: AuthenticatedUser, query: GroupOrderQueryDto) {
    const where: Prisma.GroupOrderWhereInput = {
      deletedAt: null,
      OR: [{ creatorId: user.id }, { participants: { some: { userId: user.id } } }],
      ...(query.status ? { status: apiToEnum(query.status) as GroupOrderStatus } : {}),
    };
    return this.paginate(where, query);
  }

  async adminList(query: GroupOrderQueryDto) {
    const where: Prisma.GroupOrderWhereInput = {
      deletedAt: null,
      ...(query.status ? { status: apiToEnum(query.status) as GroupOrderStatus } : {}),
      ...(query.search ? { name: { contains: query.search, mode: 'insensitive' } } : {}),
    };
    return this.paginate(where, query);
  }

  async getOne(user: AuthenticatedUser, id: string) {
    const go = await this.load(id);
    this.assertCanView(user, go);
    return serializeGroupOrder(go);
  }

  async join(user: AuthenticatedUser, dto: JoinGroupOrderDto) {
    const go = await this.prisma.groupOrder.findFirst({
      where: { joinCode: dto.joinCode.trim(), deletedAt: null },
      include: { participants: { select: { id: true, userId: true } } },
    });
    if (!go) throw new NotFoundException('Invalid join code');
    if (go.status !== GroupOrderStatus.OPEN) {
      throw new BadRequestException('This group order is not open for joining');
    }
    if (new Date() > go.orderDeadline) {
      throw new BadRequestException('The order deadline has passed');
    }

    const already = go.participants.find((p) => p.userId === user.id);
    if (!already && go.participants.length >= go.maxParticipants) {
      throw new BadRequestException('This group order is full');
    }

    if (!already) {
      await this.prisma.groupOrderParticipant.create({
        data: { groupOrderId: go.id, userId: user.id, department: dto.department },
      });
    }

    const loaded = await this.load(go.id);
    this.emit(AppEvents.GROUP_ORDER_PARTICIPANT_JOINED, loaded, {
      participantUserId: user.id,
      participantName: user.fullName,
    });
    return serializeGroupOrder(loaded);
  }

  async submitItems(user: AuthenticatedUser, id: string, dto: SubmitGroupOrderItemsDto) {
    const go = await this.prisma.groupOrder.findFirst({
      where: { id, deletedAt: null },
      include: { participants: { select: { id: true, userId: true } } },
    });
    if (!go) throw new NotFoundException('Group order not found');
    if (go.status !== GroupOrderStatus.OPEN) {
      throw new BadRequestException('This group order is no longer accepting submissions');
    }
    if (new Date() > go.orderDeadline) {
      throw new BadRequestException('The order deadline has passed');
    }

    // Ensure the user is a participant (auto-join if there is room).
    let participant = go.participants.find((p) => p.userId === user.id);
    if (!participant) {
      if (go.participants.length >= go.maxParticipants) {
        throw new BadRequestException('This group order is full');
      }
      participant = await this.prisma.groupOrderParticipant.create({
        data: { groupOrderId: id, userId: user.id },
        select: { id: true, userId: true },
      });
    }

    // Snapshot meal name/price.
    const mealIds = [...new Set(dto.items.map((i) => i.mealId))];
    const meals = await this.prisma.meal.findMany({
      where: { id: { in: mealIds }, deletedAt: null },
    });
    const mealMap = new Map(meals.map((m) => [m.id, m]));

    // Validate budget limit per person
    if (go.budgetPerPerson) {
      let total = 0;
      for (const item of dto.items) {
        const meal = mealMap.get(item.mealId);
        if (!meal) throw new BadRequestException(`Meal ${item.mealId} not found`);
        total += Number(meal.price) * item.quantity;
      }
      if (total > Number(go.budgetPerPerson)) {
        throw new BadRequestException(
          `Your selections total $${total.toFixed(2)}, which exceeds the individual budget limit of $${Number(go.budgetPerPerson).toFixed(2)}`,
        );
      }
    }

    const participantId = participant.id;
    await this.prisma.$transaction(async (tx) => {
      await tx.groupOrderItem.deleteMany({ where: { participantId } });
      await tx.groupOrderItem.createMany({
        data: dto.items.map((item) => {
          const meal = mealMap.get(item.mealId);
          if (!meal) throw new BadRequestException(`Meal ${item.mealId} not found`);
          return {
            participantId,
            mealId: meal.id,
            mealName: meal.name,
            unitPrice: meal.price,
            quantity: item.quantity,
            notes: item.notes,
          };
        }),
      });
      await tx.groupOrderParticipant.update({
        where: { id: participantId },
        data: { hasSubmitted: true, submittedAt: new Date() },
      });
    });

    await this.recomputeEstimatedTotal(id);
    const loaded = await this.load(id);
    this.emit(AppEvents.GROUP_ORDER_ITEM_ADDED, loaded, { participantUserId: user.id });
    return serializeGroupOrder(loaded);
  }

  async close(user: AuthenticatedUser, id: string) {
    const go = await this.prisma.groupOrder.findFirst({
      where: { id, deletedAt: null },
      select: { id: true, companyId: true, creatorId: true },
    });
    if (!go) throw new NotFoundException('Group order not found');
    if (user.role !== UserRole.PLATTER_ADMIN && go.companyId !== user.companyId) {
      throw new ForbiddenException('You cannot modify this group order');
    }

    await this.prisma.groupOrder.update({ where: { id }, data: { status: GroupOrderStatus.CLOSED } });
    await this.audit.log({
      actorId: user.id,
      actorRole: user.role,
      action: 'CLOSE',
      entityType: 'GroupOrder',
      entityId: id,
      companyId: go.companyId,
    });

    const loaded = await this.load(id);
    this.emit(AppEvents.GROUP_ORDER_CLOSED, loaded);
    return serializeGroupOrder(loaded);
  }

  async adminUpdateStatus(admin: AuthenticatedUser, id: string, dto: UpdateGroupOrderStatusDto) {
    const go = await this.prisma.groupOrder.findFirst({
      where: { id, deletedAt: null },
      select: { id: true },
    });
    if (!go) throw new NotFoundException('Group order not found');

    await this.prisma.groupOrder.update({
      where: { id },
      data: { status: apiToEnum(dto.status) as GroupOrderStatus },
    });
    await this.audit.log({
      actorId: admin.id,
      actorRole: admin.role,
      action: 'GROUP_ORDER_STATUS_CHANGE',
      entityType: 'GroupOrder',
      entityId: id,
      description: `Status -> ${dto.status}`,
    });

    const loaded = await this.load(id);
    this.emit(AppEvents.GROUP_ORDER_UPDATED, loaded);
    return serializeGroupOrder(loaded);
  }

  // ── internals ────────────────────────────────────────────────────────────────

  private async recomputeEstimatedTotal(id: string): Promise<void> {
    const items = await this.prisma.groupOrderItem.findMany({
      where: { participant: { groupOrderId: id } },
      select: { unitPrice: true, quantity: true },
    });
    const total = round2(
      items.reduce((sum, it) => sum + toNumberOr(it.unitPrice) * it.quantity, 0),
    );
    await this.prisma.groupOrder.update({ where: { id }, data: { estimatedTotal: decimal(total) } });
  }

  private async paginate(where: Prisma.GroupOrderWhereInput, query: GroupOrderQueryDto) {
    const { page, limit, skip, take } = resolvePagination(query);
    const [rows, total] = await this.prisma.$transaction([
      this.prisma.groupOrder.findMany({
        where,
        include: GROUP_ORDER_INCLUDE,
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.groupOrder.count({ where }),
    ]);
    return buildPaginatedResult(rows.map(serializeGroupOrder), total, page, limit);
  }

  private async load(id: string): Promise<LoadedGroupOrder> {
    const go = await this.prisma.groupOrder.findFirst({
      where: { id, deletedAt: null },
      include: GROUP_ORDER_INCLUDE,
    });
    if (!go) throw new NotFoundException('Group order not found');
    return go;
  }

  private assertCanView(user: AuthenticatedUser, go: LoadedGroupOrder): void {
    if (user.role === UserRole.PLATTER_ADMIN) return;
    if (go.creatorId === user.id) return;
    if (go.companyId && go.companyId === user.companyId) return;
    if (go.participants.some((p) => p.userId === user.id)) return;
    throw new ForbiddenException('You do not have access to this group order');
  }

  private emit(event: string, go: LoadedGroupOrder, extra: Partial<GroupOrderEvent> = {}): void {
    this.events.emit(event, {
      groupOrderId: go.id,
      companyId: go.companyId,
      groupOrder: serializeGroupOrder(go),
      ...extra,
    } satisfies GroupOrderEvent);
  }
}
