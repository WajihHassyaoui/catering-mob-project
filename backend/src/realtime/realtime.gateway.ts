import { Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import {
  ConnectedSocket,
  MessageBody,
  OnGatewayConnection,
  OnGatewayDisconnect,
  OnGatewayInit,
  SubscribeMessage,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import { UserRole } from '@prisma/client';
import { Server, Socket } from 'socket.io';
import { PrismaService } from '../prisma/prisma.service';
import { JwtPayload } from '../common/types/authenticated-user';
import { RealtimeService } from './realtime.service';

interface SocketUser {
  id: string;
  role: UserRole;
  companyId: string | null;
}

/**
 * Socket.IO gateway. Authenticates every connection with the JWT access token
 * (from `auth.token`, `query.token`, or the Authorization header) and joins the
 * socket to its user/company/admin rooms. Clients may additionally subscribe to
 * specific order / group-order rooms they are authorised to see.
 */
@WebSocketGateway({
  cors: { origin: true, credentials: true },
})
export class RealtimeGateway
  implements OnGatewayInit, OnGatewayConnection, OnGatewayDisconnect
{
  private readonly logger = new Logger(RealtimeGateway.name);

  @WebSocketServer()
  server!: Server;

  constructor(
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
    private readonly prisma: PrismaService,
    private readonly realtime: RealtimeService,
  ) {}

  afterInit(server: Server): void {
    this.realtime.bindServer(server);
    this.logger.log('Realtime gateway initialised');
  }

  async handleConnection(client: Socket): Promise<void> {
    try {
      const token = this.extractToken(client);
      if (!token) throw new Error('Missing auth token');

      const payload = this.jwt.verify<JwtPayload>(token, {
        secret: this.config.get<string>('jwt.accessSecret'),
      });
      if (payload.type !== 'access') throw new Error('Invalid token type');

      const user = await this.prisma.user.findFirst({
        where: { id: payload.sub, deletedAt: null },
        select: { id: true, role: true, companyId: true, isActive: true },
      });
      if (!user || !user.isActive) throw new Error('Account inactive');

      const socketUser: SocketUser = { id: user.id, role: user.role, companyId: user.companyId };
      client.data.user = socketUser;

      client.join(`user:${user.id}`);
      if (user.companyId) client.join(`company:${user.companyId}`);
      if (user.role === UserRole.PLATTER_ADMIN) client.join('admin');

      client.emit('connected', { user_id: user.id, rooms: this.roomsFor(socketUser) });
      this.logger.debug(`Socket connected: user ${user.id}`);
    } catch (err) {
      this.logger.debug(`Socket auth failed: ${(err as Error).message}`);
      client.emit('error', { message: 'Unauthorized socket connection' });
      client.disconnect(true);
    }
  }

  handleDisconnect(client: Socket): void {
    const user = client.data.user as SocketUser | undefined;
    if (user) this.logger.debug(`Socket disconnected: user ${user.id}`);
  }

  @SubscribeMessage('subscribe:order')
  async subscribeOrder(
    @ConnectedSocket() client: Socket,
    @MessageBody() body: { order_id?: string; orderId?: string },
  ): Promise<{ ok: boolean }> {
    const user = client.data.user as SocketUser | undefined;
    const orderId = body?.order_id ?? body?.orderId;
    if (!user || !orderId) return { ok: false };

    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
      select: { userId: true, companyId: true },
    });
    const allowed =
      !!order &&
      (user.role === UserRole.PLATTER_ADMIN ||
        order.userId === user.id ||
        (!!order.companyId && order.companyId === user.companyId));

    if (allowed) {
      client.join(`order:${orderId}`);
      return { ok: true };
    }
    return { ok: false };
  }

  @SubscribeMessage('subscribe:group-order')
  async subscribeGroupOrder(
    @ConnectedSocket() client: Socket,
    @MessageBody() body: { group_order_id?: string; groupOrderId?: string },
  ): Promise<{ ok: boolean }> {
    const user = client.data.user as SocketUser | undefined;
    const groupOrderId = body?.group_order_id ?? body?.groupOrderId;
    if (!user || !groupOrderId) return { ok: false };

    const go = await this.prisma.groupOrder.findUnique({
      where: { id: groupOrderId },
      select: { creatorId: true, companyId: true, participants: { select: { userId: true } } },
    });
    const allowed =
      !!go &&
      (user.role === UserRole.PLATTER_ADMIN ||
        go.creatorId === user.id ||
        (!!go.companyId && go.companyId === user.companyId) ||
        go.participants.some((p) => p.userId === user.id));

    if (allowed) {
      client.join(`group-order:${groupOrderId}`);
      return { ok: true };
    }
    return { ok: false };
  }

  private extractToken(client: Socket): string | undefined {
    const auth = client.handshake.auth as { token?: string } | undefined;
    if (auth?.token) return auth.token.replace(/^Bearer\s+/i, '');
    const query = client.handshake.query?.token;
    if (typeof query === 'string') return query.replace(/^Bearer\s+/i, '');
    const header = client.handshake.headers?.authorization;
    if (header) return header.replace(/^Bearer\s+/i, '');
    return undefined;
  }

  private roomsFor(user: SocketUser): string[] {
    const rooms = [`user:${user.id}`];
    if (user.companyId) rooms.push(`company:${user.companyId}`);
    if (user.role === UserRole.PLATTER_ADMIN) rooms.push('admin');
    return rooms;
  }
}
