import { customAlphabet } from 'nanoid';

// Unambiguous alphabet (no 0/O, 1/I/L) for human-readable codes.
const CODE_ALPHABET = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
const code = customAlphabet(CODE_ALPHABET, 8);

/** Short, human-friendly code (e.g. group-order join code, company invite code). */
export function generateCode(length = 8): string {
  return customAlphabet(CODE_ALPHABET, length)();
}

/** e.g. ORD-20260618-7F3KQ9 */
export function generateOrderNumber(): string {
  return `ORD-${dateStamp()}-${code().slice(0, 5)}`;
}

/** e.g. INV-20260618-7F3KQ9 */
export function generateInvoiceNumber(): string {
  return `INV-${dateStamp()}-${code().slice(0, 5)}`;
}

function dateStamp(date = new Date()): string {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, '0');
  const d = String(date.getUTCDate()).padStart(2, '0');
  return `${y}${m}${d}`;
}
