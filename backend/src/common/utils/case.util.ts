/**
 * Deep camelCase <-> snake_case conversion used at the API edge so the NestJS
 * codebase stays idiomatic camelCase while the Flutter app speaks snake_case.
 *
 * - Responses: `keysToSnake` (also unwraps Prisma `Decimal` to a JSON number).
 * - Requests:  `keysToCamel` (so DTOs can be plain camelCase classes).
 *
 * `OPAQUE_KEYS` are free-form JSON columns whose *inner* keys must be preserved
 * verbatim (e.g. the member `permissions` map is itself snake_case on the wire).
 * NOTE: deliberately excludes `data` — that is the pagination envelope key and
 * its contents must be transformed like everything else.
 */
const OPAQUE_KEYS = new Set(['permissions', 'metadata']);

function isPlainObject(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== 'object') return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}

function isDecimal(value: unknown): boolean {
  return (
    typeof value === 'object' &&
    value !== null &&
    (value as { constructor?: { name?: string } }).constructor?.name === 'Decimal' &&
    typeof (value as { toNumber?: unknown }).toNumber === 'function'
  );
}

export function camelToSnakeKey(key: string): string {
  return key.replace(/([a-z0-9])([A-Z])/g, '$1_$2').toLowerCase();
}

export function snakeToCamelKey(key: string): string {
  return key.replace(/_+([a-z0-9])/g, (_match, char: string) => char.toUpperCase());
}

function deepTransform(value: unknown, keyFn: (key: string) => string): unknown {
  if (Array.isArray(value)) {
    return value.map((item) => deepTransform(item, keyFn));
  }
  if (isDecimal(value)) {
    return Number((value as { toString(): string }).toString());
  }
  if (value instanceof Date) {
    return value; // JSON.stringify renders this as an ISO-8601 string
  }
  if (isPlainObject(value)) {
    const out: Record<string, unknown> = {};
    for (const [key, val] of Object.entries(value)) {
      const newKey = keyFn(key);
      // Preserve the inner shape of opaque JSON blobs verbatim.
      out[newKey] = OPAQUE_KEYS.has(key) ? val : deepTransform(val, keyFn);
    }
    return out;
  }
  return value;
}

/** Convert all object keys to snake_case and Decimals to numbers (for responses). */
export function keysToSnake<T = unknown>(value: T): unknown {
  return deepTransform(value, camelToSnakeKey);
}

/** Convert all object keys to camelCase (for incoming request bodies/queries). */
export function keysToCamel<T = unknown>(value: T): unknown {
  return deepTransform(value, snakeToCamelKey);
}
