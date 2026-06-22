import { CallHandler, ExecutionContext, Injectable, NestInterceptor } from '@nestjs/common';
import { Observable } from 'rxjs';
import { map } from 'rxjs/operators';
import { keysToSnake } from '../utils/case.util';

/**
 * Converts every successful response body to snake_case and unwraps Prisma
 * `Decimal` values to plain JSON numbers — matching what the Flutter models
 * (`*_model.dart`) expect. Services stay camelCase; the wire stays snake_case.
 */
@Injectable()
export class ResponseTransformInterceptor implements NestInterceptor {
  intercept(_context: ExecutionContext, next: CallHandler): Observable<unknown> {
    return next.handle().pipe(map((data) => keysToSnake(data)));
  }
}
