import { Prisma } from '@prisma/client';

type DecimalLike = Prisma.Decimal | number | string | null | undefined;

/** Convert a Prisma Decimal (or numeric) to a JSON number, or null. */
export function toNumber(value: DecimalLike): number | null {
  if (value === null || value === undefined) return null;
  if (typeof value === 'number') return value;
  return Number(value.toString());
}

/** Convert to a number with a fallback (default 0) — never null. */
export function toNumberOr(value: DecimalLike, fallback = 0): number {
  const n = toNumber(value);
  return n === null ? fallback : n;
}

/** Round a number to 2 decimal places (currency). */
export function round2(value: number): number {
  return Math.round((value + Number.EPSILON) * 100) / 100;
}

/** Build a Prisma.Decimal from a number (for writes). */
export function decimal(value: number): Prisma.Decimal {
  return new Prisma.Decimal(round2(value));
}
