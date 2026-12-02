export function toLocalDateIso(date: Date = new Date()): string {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

export function getLocalDateKey(value?: string | Date | null): string {
  if (!value) return '';
  if (value instanceof Date) return toLocalDateIso(value);
  const trimmed = value.trim();
  if (/^\d{4}-\d{2}-\d{2}$/.test(trimmed)) return trimmed;
  const parsed = new Date(trimmed);
  if (Number.isNaN(parsed.getTime())) return trimmed.slice(0, 10);
  return toLocalDateIso(parsed);
}

export function parseLocalDate(isoOrDate: string): Date {
  const key = getLocalDateKey(isoOrDate);
  const [y, m, d] = key.split('-').map(Number);
  if (y && m && d) {
    return new Date(y, m - 1, d, 12, 0, 0);
  }
  const parsed = new Date(isoOrDate);
  return Number.isNaN(parsed.getTime()) ? new Date() : parsed;
}
