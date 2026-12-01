const API_URL = import.meta.env.VITE_API_URL ?? 'http://localhost:3000/api';

export type ApiResponse<T> = {
  success: boolean;
  data?: T;
  error?: string;
  message?: string;
};

function getToken() {
  return localStorage.getItem('biomedic_token');
}

export async function request<T>(path: string, options: RequestInit = {}): Promise<T> {
  const token = getToken();
  const headers = new Headers(options.headers);

  if (!headers.has('Content-Type') && options.body) {
    headers.set('Content-Type', 'application/json');
  }

  if (token) {
    headers.set('Authorization', `Bearer ${token}`);
  }

  const response = await fetch(`${API_URL}${path}`, {
    ...options,
    headers,
  });

  const payload = (await response.json().catch(() => null)) as ApiResponse<T> | null;

  if (!response.ok || !payload?.success) {
    throw new Error(payload?.error ?? 'Error de comunicacion con el servidor');
  }

  return payload.data as T;
}

const DATE_ONLY = /^(\d{4})-(\d{2})-(\d{2})$/;

/**
 * Convierte el valor de la API a Date. Las fechas sin hora ("2026-11-04")
 * se crean como fecha local: `new Date('2026-11-04')` las toma como medianoche
 * UTC y en Colombia (UTC-5) se mostraban como el día anterior.
 */
function parseApiDate(value: unknown): Date {
  const text = String(value);
  const match = DATE_ONLY.exec(text);
  if (match) {
    return new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]));
  }
  return new Date(text);
}

export function asDate(value: unknown): Date {
  return value ? parseApiDate(value) : new Date('');
}

export function optionalDate(value: unknown): Date | undefined {
  return value ? parseApiDate(value) : undefined;
}

/**
 * Convierte montos de la API a numero. El backend serializa los Decimal como texto
 * ("20000.00"); sumarlos sin convertir concatenaba textos y daba NaN en los reportes.
 */
export function asNumber(value: unknown): number | undefined {
  if (value === null || value === undefined || value === '') return undefined;
  const n = Number(value);
  return Number.isFinite(n) ? n : undefined;
}

/** Fecha local en formato "YYYY-MM-DD" (para inputs type="date" y la API). */
export function toInputDate(date: Date = new Date()): string {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}
