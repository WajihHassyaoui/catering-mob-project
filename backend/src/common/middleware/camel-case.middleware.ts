import { Injectable, NestMiddleware } from '@nestjs/common';
import { NextFunction, Request, Response } from 'express';
import { keysToCamel } from '../utils/case.util';

/**
 * Converts incoming snake_case request body and query keys to camelCase before
 * DTO validation, so the rest of the app uses idiomatic camelCase. JSON columns
 * such as `permissions`/`metadata` are preserved verbatim (see OPAQUE_KEYS).
 */
@Injectable()
export class CamelCaseMiddleware implements NestMiddleware {
  use(req: Request, _res: Response, next: NextFunction): void {
    if (req.body && typeof req.body === 'object') {
      req.body = keysToCamel(req.body);
    }
    if (req.query && typeof req.query === 'object') {
      try {
        // Express 4 allows reassigning req.query; guard in case the platform doesn't.
        req.query = keysToCamel(req.query) as Request['query'];
      } catch {
        /* leave query untouched */
      }
    }
    next();
  }
}
