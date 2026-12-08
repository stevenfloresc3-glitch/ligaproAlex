export interface SupabaseConfig {
  url: string;
  anonKey: string;
  serviceKey: string;
}

export class SupabaseRequestError extends Error {
  constructor(message: string, readonly status: number, readonly code?: string) {
    super(message);
    this.name = 'SupabaseRequestError';
  }
}

export function getSupabaseConfig(): SupabaseConfig | null {
  const env = (globalThis as typeof globalThis & { process?: { env?: Record<string, string | undefined> } }).process?.env ?? {};
  const url = (env.SUPABASE_URL || env.VITE_SUPABASE_URL || '').replace(/\/$/, '');
  const anonKey = env.SUPABASE_PUBLISHABLE_KEY || env.SUPABASE_ANON_KEY
    || env.VITE_SUPABASE_PUBLISHABLE_KEY || env.VITE_SUPABASE_ANON_KEY || '';
  const serviceKey = env.SUPABASE_SECRET_KEY || env.SUPABASE_SERVICE_ROLE_KEY || '';
  return url && anonKey && serviceKey ? { url, anonKey, serviceKey } : null;
}

export async function supabaseAdminRequest<T>(config: SupabaseConfig, path: string, init: RequestInit = {}): Promise<T> {
  const headers = new Headers(init.headers);
  headers.set('apikey', config.serviceKey);
  if (config.serviceKey.startsWith('sb_secret_')) headers.delete('Authorization');
  else headers.set('Authorization', `Bearer ${config.serviceKey}`);
  if (init.body && !headers.has('Content-Type')) headers.set('Content-Type', 'application/json');
  const response = await fetch(`${config.url}/rest/v1/${path}`, {
    ...init,
    headers,
  });
  const payload = await response.json().catch(() => null) as Record<string, unknown> | null;
  if (!response.ok) {
    const message = typeof payload?.message === 'string' ? payload.message : `Supabase devolvió HTTP ${response.status}`;
    const code = typeof payload?.code === 'string' ? payload.code : undefined;
    throw new SupabaseRequestError(message, response.status, code);
  }
  return payload as T;
}

export function postgrestPath(table: string, query: Record<string, string>) {
  const params = new URLSearchParams(query);
  return `${table}?${params.toString()}`;
}
