import { PROFILE_AVATARS, type ProfileAvatarId } from '../../src/types/profile';
import type { UserRole } from '../../src/types/tournament';
import { getSupabaseConfig, postgrestPath, supabaseAdminRequest, SupabaseRequestError } from '../../src/lib/supabaseServer';

const allowedRoles = new Set<UserRole>(['publico', 'delegado', 'comisario', 'admin']);
const allowedAvatarIds = new Set<ProfileAvatarId>(PROFILE_AVATARS.map((avatar) => avatar.id));

async function authenticate(request: Request, config: NonNullable<ReturnType<typeof getSupabaseConfig>>) {
  const token = request.headers.get('authorization')?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!token) return null;
  const response = await fetch(`${config.url}/auth/v1/user`, {
    headers: { apikey: config.anonKey, Authorization: `Bearer ${token}` },
  });
  if (!response.ok) return null;
  const user = await response.json() as { id?: unknown };
  return typeof user.id === 'string' && user.id.length > 0 ? user.id : null;
}

async function getProfile(config: NonNullable<ReturnType<typeof getSupabaseConfig>>, userId: string) {
  const [roles, profiles] = await Promise.all([
    supabaseAdminRequest<Array<{ role?: unknown }>>(config, postgrestPath('app_user_roles', {
      select: 'role', user_id: `eq.${userId}`, limit: '1',
    })),
    supabaseAdminRequest<Array<{ display_name?: unknown; avatar_id?: unknown; favorite_club_id?: unknown }>>(config, postgrestPath('app_user_profiles', {
      select: 'display_name,avatar_id,favorite_club_id', user_id: `eq.${userId}`, limit: '1',
    })),
  ]);
  const row = profiles[0];
  const role = roles[0]?.role;
  return {
    role: typeof role === 'string' && allowedRoles.has(role as UserRole) ? role as UserRole : 'publico',
    profile: {
      displayName: typeof row?.display_name === 'string' ? row.display_name : '',
      avatarId: typeof row?.avatar_id === 'string' && allowedAvatarIds.has(row.avatar_id as ProfileAvatarId)
        ? row.avatar_id as ProfileAvatarId
        : 'ball',
      favoriteClubId: typeof row?.favorite_club_id === 'string' ? row.favorite_club_id : '',
    },
  };
}

export default async function handler(request: Request) {
  if (!['GET', 'POST'].includes(request.method)) {
    return Response.json({ error: 'Método no permitido' }, { status: 405 });
  }

  const config = getSupabaseConfig();
  if (!config) {
    return Response.json({ error: 'Faltan las claves de Supabase en la configuración de Netlify.' }, { status: 503 });
  }

  let userId: string | null;
  try {
    userId = await authenticate(request, config);
  } catch {
    userId = null;
  }
  if (!userId) {
    return Response.json({ error: 'La sesión de Supabase no es válida. Inicia sesión de nuevo.' }, { status: 401, headers: { 'Cache-Control': 'no-store' } });
  }

  try {
    if (request.method === 'POST') {
      let body: unknown;
      try { body = await request.json(); } catch {
        return Response.json({ error: 'El perfil enviado no es válido' }, { status: 400 });
      }
      if (typeof body !== 'object' || body === null) {
        return Response.json({ error: 'El perfil enviado no es válido' }, { status: 400 });
      }

      const input = body as Record<string, unknown>;
      const displayName = typeof input.displayName === 'string' ? input.displayName.trim() : '';
      const avatarId = input.avatarId;
      const favoriteClubId = input.favoriteClubId;
      if (displayName.length > 60) return Response.json({ error: 'El nombre debe tener 60 caracteres o menos' }, { status: 400 });
      if (typeof avatarId !== 'string' || !allowedAvatarIds.has(avatarId as ProfileAvatarId)) {
        return Response.json({ error: 'Selecciona un avatar válido' }, { status: 400 });
      }
      const isUuid = typeof favoriteClubId === 'string'
        && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(favoriteClubId);
      if (favoriteClubId !== null && !isUuid) return Response.json({ error: 'Selecciona un equipo válido' }, { status: 400 });

      await supabaseAdminRequest<unknown>(config, postgrestPath('app_user_profiles', { on_conflict: 'user_id' }), {
        method: 'POST',
        headers: { Prefer: 'resolution=merge-duplicates,return=minimal' },
        body: JSON.stringify({
          user_id: userId,
          display_name: displayName || null,
          avatar_id: avatarId,
          favorite_club_id: favoriteClubId,
          updated_at: new Date().toISOString(),
        }),
      });
    }

    return Response.json(await getProfile(config, userId), { headers: { 'Cache-Control': 'no-store' } });
  } catch (cause) {
    const error = cause instanceof SupabaseRequestError ? cause : null;
    console.error(`LigaPro Supabase profile query failed: ${error?.code ?? error?.status ?? 'UNKNOWN'}`);
    return Response.json(
      { error: 'No se pudo consultar o guardar el perfil en Supabase.' },
      { status: 503, headers: { 'Cache-Control': 'no-store' } },
    );
  }
}
