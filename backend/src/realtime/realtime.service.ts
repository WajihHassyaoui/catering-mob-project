import { Injectable, Logger } from '@nestjs/common';
import { Server } from 'socket.io';
import { keysToSnake } from '../common/utils/case.util';

/**
 * Thin emit facade over the Socket.IO server. The gateway binds the server here
 * once it is initialised; event listeners and (optionally) services use these
 * helpers so they never touch the raw server.
 *
 * Rooms: user:{userId}, company:{companyId}, order:{orderId},
 *        group-order:{groupOrderId}, admin
 */
@Injectable()
export class RealtimeService {
  private readonly logger = new Logger(RealtimeService.name);
  private server?: Server;

  bindServer(server: Server): void {
    this.server = server;
  }

  private emit(room: string, event: string, payload: unknown): void {
    if (!this.server) {
      this.logger.debug(`Socket server not ready; dropped "${event}" -> ${room}`);
      return;
    }
    // Socket payloads bypass the HTTP interceptor, so snake_case them here to
    // keep the wire format identical to REST responses.
    this.server.to(room).emit(event, keysToSnake(payload));
  }

  emitToUser(userId: string, event: string, payload: unknown): void {
    this.emit(`user:${userId}`, event, payload);
  }

  emitToCompany(companyId: string, event: string, payload: unknown): void {
    this.emit(`company:${companyId}`, event, payload);
  }

  emitToOrder(orderId: string, event: string, payload: unknown): void {
    this.emit(`order:${orderId}`, event, payload);
  }

  emitToGroupOrder(groupOrderId: string, event: string, payload: unknown): void {
    this.emit(`group-order:${groupOrderId}`, event, payload);
  }

  emitToAdmin(event: string, payload: unknown): void {
    this.emit('admin', event, payload);
  }
}
