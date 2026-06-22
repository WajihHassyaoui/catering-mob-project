import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { Request, Response } from 'express';

interface ErrorBody {
  status_code: number;
  message: string;
  error: string;
  path: string;
  timestamp: string;
  details?: unknown;
}

/**
 * Single global filter that normalises every error into the snake_case envelope
 * the Flutter client understands (`message` is read by the Dio interceptor).
 * Handles HttpExceptions, Prisma known-request errors, and unexpected errors.
 */
@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  private readonly logger = new Logger('ExceptionFilter');

  catch(exception: unknown, host: ArgumentsHost): void {
    const ctx = host.switchToHttp();
    const response = ctx.getResponse<Response>();
    const request = ctx.getRequest<Request>();

    const body = this.toErrorBody(exception, request.url);

    if (body.status_code >= HttpStatus.INTERNAL_SERVER_ERROR) {
      this.logger.error(
        `${request.method} ${request.url} -> ${body.status_code}: ${body.message}`,
        exception instanceof Error ? exception.stack : undefined,
      );
    } else {
      this.logger.warn(`${request.method} ${request.url} -> ${body.status_code}: ${body.message}`);
    }

    response.status(body.status_code).json(body);
  }

  private toErrorBody(exception: unknown, path: string): ErrorBody {
    const base = { path, timestamp: new Date().toISOString() };

    if (exception instanceof HttpException) {
      const status = exception.getStatus();
      const res = exception.getResponse();
      let message: string;
      let details: unknown;

      if (typeof res === 'string') {
        message = res;
      } else if (typeof res === 'object' && res !== null) {
        const r = res as { message?: string | string[]; error?: string };
        if (Array.isArray(r.message)) {
          message = r.message[0];
          details = r.message;
        } else {
          message = r.message ?? r.error ?? exception.message;
        }
      } else {
        message = exception.message;
      }

      return { ...base, status_code: status, error: HttpStatus[status] ?? 'ERROR', message, details };
    }

    if (exception instanceof Prisma.PrismaClientKnownRequestError) {
      return { ...base, ...this.mapPrismaError(exception) };
    }

    if (exception instanceof Prisma.PrismaClientValidationError) {
      return {
        ...base,
        status_code: HttpStatus.BAD_REQUEST,
        error: 'BAD_REQUEST',
        message: 'Invalid data provided to the database query',
      };
    }

    return {
      ...base,
      status_code: HttpStatus.INTERNAL_SERVER_ERROR,
      error: 'INTERNAL_SERVER_ERROR',
      message:
        exception instanceof Error ? exception.message : 'An unexpected error occurred',
    };
  }

  private mapPrismaError(e: Prisma.PrismaClientKnownRequestError): {
    status_code: number;
    error: string;
    message: string;
  } {
    switch (e.code) {
      case 'P2002': {
        const target = (e.meta?.target as string[] | undefined)?.join(', ') ?? 'field';
        return {
          status_code: HttpStatus.CONFLICT,
          error: 'CONFLICT',
          message: `A record with this ${target} already exists`,
        };
      }
      case 'P2025':
        return {
          status_code: HttpStatus.NOT_FOUND,
          error: 'NOT_FOUND',
          message: (e.meta?.cause as string) ?? 'The requested record was not found',
        };
      case 'P2003':
        return {
          status_code: HttpStatus.BAD_REQUEST,
          error: 'BAD_REQUEST',
          message: 'Related record does not exist (foreign key constraint failed)',
        };
      case 'P2000':
        return {
          status_code: HttpStatus.BAD_REQUEST,
          error: 'BAD_REQUEST',
          message: 'A provided value is too long for the field',
        };
      default:
        return {
          status_code: HttpStatus.BAD_REQUEST,
          error: 'BAD_REQUEST',
          message: `Database error (${e.code})`,
        };
    }
  }
}
