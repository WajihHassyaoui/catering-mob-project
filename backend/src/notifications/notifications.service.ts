import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { NotificationType, Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { AppEvents, NotificationCreatedEvent } from '../common/events/app-events';
import { PaginationQueryDto } from '../common/dto/pagination-query.dto';
import { serializeNotification } from '../common/serializers/notification.serializer';
import { buildPaginatedResult, resolvePagination } from '../common/utils/pagination.util';

export interface CreateNotificationInput {
  userId: string;
  type: NotificationType;
  title: string;
  body: string;
  referenceId?: string | null;
  data?: Record<string, unknown>;
}

@Injectable()
export class NotificationsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly events: EventEmitter2,
  ) {}

  /** Persist a notification and push it to the user's socket room. */
  async create(input: CreateNotificationInput) {
    const notification = await this.prisma.notification.create({
      data: {
        userId: input.userId,
        type: input.type,
        title: input.title,
        body: input.body,
        referenceId: input.referenceId ?? null,
        data: (input.data ?? undefined) as Prisma.InputJsonValue | undefined,
      },
    });

    const serialized = serializeNotification(notification);
    this.events.emit(AppEvents.NOTIFICATION_CREATED, {
      userId: input.userId,
      type: input.type,
      notification: serialized,
    } satisfies NotificationCreatedEvent);

    return serialized;
  }

  async listForUser(userId: string, query: PaginationQueryDto & { unread?: string }) {
    const { page, limit, skip, take } = resolvePagination(query);
    const where: Prisma.NotificationWhereInput = {
      userId,
      ...(query.unread === 'true' ? { isRead: false } : {}),
    };

    const [rows, total, unreadCount] = await this.prisma.$transaction([
      this.prisma.notification.findMany({ where, orderBy: { createdAt: 'desc' }, skip, take }),
      this.prisma.notification.count({ where }),
      this.prisma.notification.count({ where: { userId, isRead: false } }),
    ]);

    const result = buildPaginatedResult(rows.map(serializeNotification), total, page, limit);
    return { ...result, meta: { ...result.meta, unreadCount } };
  }

  async markRead(userId: string, id: string) {
    const notification = await this.prisma.notification.findUnique({ where: { id } });
    if (!notification) throw new NotFoundException('Notification not found');
    if (notification.userId !== userId) throw new ForbiddenException('Not your notification');

    const updated = await this.prisma.notification.update({
      where: { id },
      data: { isRead: true, readAt: new Date() },
    });
    return serializeNotification(updated);
  }

  async markAllRead(userId: string) {
    const result = await this.prisma.notification.updateMany({
      where: { userId, isRead: false },
      data: { isRead: true, readAt: new Date() },
    });
    return { message: 'All notifications marked as read', updated: result.count };
  }
}
