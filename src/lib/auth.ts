const supabaseUrl = import.meta.env.VITE_SUPABASE_URL?.replace(/\/$/, '') ?? '';
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY || import.meta.env.VITE_SUPABASE_ANON_KEY || '';
const storageKey = 'ligapro-supabase-auth-v1';

export interface SupabaseUser {
  id: string;
  email: string;
  user_metadata?: Record<string, unknown>;
}

export interface SupabaseSession {
  access_token: string;
  refresh_token: string;
  expires_at: number;
  user: SupabaseUser;
}

export const authConfigured = Boolean(supabaseUrl && supabaseAnonKey);

function readSession(): SupabaseSession | null {
  try {
    const raw = localStorage.getItem(storageKey);
    if (!raw) return null;
    const value = JSON.parse(raw) as Partial<SupabaseSession>;
    if (typeof value.access_token !== 'string' || typeof value.refresh_token !== 'string') return null;
    return value as SupabaseSession;
  } catch {
    return null;
  }
}

function saveSession(session: SupabaseSession | null) {
  try {
    if (session) localStorage.setItem(storageKey, JSON.stringify(session));
    else localStorage.removeItem(storageKey);
  } catch {
    throw new Error('El navegador no pudo guardar la sesión. Habilita el almacenamiento del sitio e inténtalo de nuevo.');
  }
}

function sessionFromResponse(value: Record<string, unknown>): SupabaseSession | null {
  const user = value.user as SupabaseUser | undefined;
  if (typeof value.access_token !== 'string' || typeof value.refresh_token !== 'string' || !user?.id || !user.email) return null;
  const expiresIn = typeof value.expires_in === 'number' ? value.expires_in : 3600;
  const expiresAt = typeof value.expires_at === 'number' ? value.expires_at : Math.floor(Date.now() / 1000) + expiresIn;
  return { access_token: value.access_token, refresh_token: value.refresh_token, expires_at: expiresAt, user };
}

async function authRequest(path: string, body?: Record<string, unknown>, accessToken?: string) {
  if (!authConfigured) throw new Error('Falta configurar VITE_SUPABASE_URL y VITE_SUPABASE_PUBLISHABLE_KEY en Netlify.');
  const response = await fetch(`${supabaseUrl}/auth/v1/${path}`, {
    method: body ? 'POST' : 'GET',
    headers: {
      apikey: supabaseAnonKey,
      ...(accessToken ? { Authorization: `Bearer ${accessToken}` } : {}),
      ...(body ? { 'Content-Type': 'application/json' } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  const payload = await response.json().catch(() => ({})) as Record<string, unknown>;
  if (!response.ok) {
    const message = [payload.msg, payload.message, payload.error_description, payload.error]
      .find((value): value is string => typeof value === 'string' && value.trim().length > 0);
    const code = [payload.code, payload.error_code]
      .find((value): value is string => typeof value === 'string' && value.trim().length > 0);
    const reason = message || (code ? `código ${code}` : `HTTP ${response.status}`);
    throw new Error(`Supabase Auth: ${reason} (HTTP ${response.status}).`);
  }
  return payload;
}

async function acceptAuthCallback() {
  if (typeof window === 'undefined' || !window.location.hash.includes('access_token=')) return;
  const params = new URLSearchParams(window.location.hash.slice(1));
  const accessToken = params.get('access_token');
  const refreshToken = params.get('refresh_token');
  if (!accessToken || !refreshToken) return;
  const user = await authRequest('user', undefined, accessToken) as SupabaseUser;
  const expiresIn = Number(params.get('expires_in') || 3600);
  saveSession({ access_token: accessToken, refresh_token: refreshToken, expires_at: Math.floor(Date.now() / 1000) + expiresIn, user });
  window.history.replaceState({}, document.title, `${window.location.pathname}${window.location.search}`);
}

export async function getSupabaseSession(): Promise<SupabaseSession | null> {
  await acceptAuthCallback();
  let session = readSession();
  if (!session) return null;
  if (session.expires_at > Math.floor(Date.now() / 1000) + 60) return session;
  try {
    const payload = await authRequest('token?grant_type=refresh_token', { refresh_token: session.refresh_token });
    const refreshed = sessionFromResponse(payload);
    if (!refreshed) throw new Error('La sesión renovada no tiene los datos esperados.');
    saveSession(refreshed);
    return refreshed;
  } catch (error) {
    saveSession(null);
    throw error;
  }
}

export async function getSupabaseAuthToken() {
  return (await getSupabaseSession())?.access_token;
}

export async function signUpWithEmail(email: string, password: string, displayName: string) {
  const redirectTo = typeof window === 'undefined' ? undefined : window.location.origin;
  const path = `signup${redirectTo ? `?redirect_to=${encodeURIComponent(redirectTo)}` : ''}`;
  const payload = await authRequest(path, { email, password, data: { name: displayName, display_name: displayName } });
  const session = sessionFromResponse(payload);
  if (session) saveSession(session);
  return { user: payload.user as SupabaseUser | undefined, session };
}

export async function signInWithEmail(email: string, password: string) {
  const payload = await authRequest('token?grant_type=password', { email, password });
  const session = sessionFromResponse(payload);
  if (!session) throw new Error('Supabase inició el acceso pero no devolvió una sesión.');
  saveSession(session);
  return session;
}

export async function signOutSupabase() {
  const session = readSession();
  try {
    if (session) await authRequest('logout', {}, session.access_token);
  } catch {
    // Remove the local session even if Supabase cannot revoke it remotely.
  } finally {
    saveSession(null);
  }
}

