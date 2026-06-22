import { Notification, NotificationType } from '@prisma/client';

/** Map the detailed enum to the simple category the Flutter UI groups by. */
const NOTIFICATION_TYPE_MAP: Record<NotificationType, string> = {
  ORDER_UPDATE: 'order',
  GROUP_ORDER_INVITE: 'group_order',
  COMPANY_APPROVAL: 'company',
  CATERING_QUOTE: 'catering',
  INVOICE_UPDATE: 'invoice',
  PAYMENT_UPDATE: 'payment',
};

export function serializeNotification(notification: Notification) {
  return {
    id: notification.id,
    userId: notification.userId,
    title: notification.title,
    body: notification.body,
    type: NOTIFICATION_TYPE_MAP[notification.type] ?? 'system',
    referenceId: notification.referenceId ?? null,
    isRead: notification.isRead,
    createdAt: notification.createdAt,
  };
}
