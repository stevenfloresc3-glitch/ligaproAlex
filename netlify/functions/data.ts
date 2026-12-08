import { getSupabaseConfig, postgrestPath, supabaseAdminRequest, SupabaseRequestError } from '../../src/lib/supabaseServer';

interface TournamentRow {
  id: string;
  series: string;
  season: { year: number } | null;
}

interface MatchRow {
  id: string;
  home_club_id: string;
  away_club_id: string;
  kickoff_at: string | null;
  status: string;
  home_goals: number | null;
  away_goals: number | null;
  round: {
    number: number;
    phase: { type: string; tournament: { series: string; season: { year: number } | null } | null } | null;
  } | null;
  stadium: { name: string; city: string } | null;
}

export default async function handler() {
  const config = getSupabaseConfig();
  if (!config) {
    return Response.json({ error: 'Faltan las claves de Supabase en la configuración de Netlify.' }, { status: 503 });
  }

  try {
    const [clubs, tournaments, allMatches] = await Promise.all([
      supabaseAdminRequest<Record<string, unknown>[]>(config, postgrestPath('clubs', {
        select: 'id,name,short_name,logo_url,is_affiliate,stadium:stadiums(name,city)',
        order: 'name.asc',
      })),
      supabaseAdminRequest<TournamentRow[]>(config, postgrestPath('tournaments', {
        select: 'id,series,season:seasons!inner(year)',
        series: 'eq.A',
      })),
      supabaseAdminRequest<MatchRow[]>(config, postgrestPath('matches', {
        select: 'id,home_club_id,away_club_id,kickoff_at,status,home_goals,away_goals,round:rounds!inner(number,phase:phases!inner(type,tournament:tournaments!inner(series,season:seasons!inner(year)))),stadium:stadiums(name,city)',
        order: 'kickoff_at.asc.nullslast',
        limit: '300',
      })),
    ]);

    const latestTournament = tournaments
      .filter((row) => row.series === 'A' && typeof row.season?.year === 'number')
      .sort((a, b) => (b.season?.year ?? 0) - (a.season?.year ?? 0))[0];

    let standings: Record<string, unknown>[] = [];
    let matches: MatchRow[] = [];
    if (latestTournament) {
      [standings, matches] = await Promise.all([
        supabaseAdminRequest<Record<string, unknown>[]>(config, postgrestPath('v_standings_cumulative', {
          select: 'position,club_id,club_name,short_name,pj,pg,pe,pp,gf,gc,dg,pts',
          tournament_id: `eq.${latestTournament.id}`,
          order: 'position.asc',
        })),
        Promise.resolve(allMatches.filter((match) => {
          const tournament = match.round?.phase?.tournament;
          return tournament?.series === 'A' && tournament.season?.year === latestTournament.season?.year;
        }).sort((a, b) => (a.round?.number ?? 0) - (b.round?.number ?? 0))),
      ]);
    }

    const normalizedClubs = clubs.map((row) => {
      const stadium = row.stadium as { name?: unknown; city?: unknown } | null;
      return {
        ...row,
        stadium: typeof stadium?.name === 'string' ? stadium.name : null,
        city: typeof stadium?.city === 'string' ? stadium.city : null,
      };
    });

    const normalizedMatches = matches.map((match) => ({
      id: match.id,
      home_club_id: match.home_club_id,
      away_club_id: match.away_club_id,
      kickoff_at: match.kickoff_at,
      status: match.status,
      home_goals: match.home_goals,
      away_goals: match.away_goals,
      round_number: match.round?.number ?? null,
      phase_type: match.round?.phase?.type ?? null,
      stadium: match.stadium?.name ?? null,
      city: match.stadium?.city ?? null,
    }));

    return Response.json({ clubs: normalizedClubs, standings, matches: normalizedMatches }, {
      headers: { 'Cache-Control': 'public, max-age=30, s-maxage=60' },
    });
  } catch (cause) {
    const error = cause instanceof SupabaseRequestError ? cause : null;
    const causeName = cause instanceof Error ? cause.name : 'UnknownError';
    const causeMessage = cause instanceof Error ? cause.message : String(cause);
    const errorCode = error?.code ?? (error ? `HTTP_${error.status}` : cause instanceof TypeError ? 'NETWORK_ERROR' : 'INTERNAL_ERROR');
    console.error(`LigaPro Supabase data query failed: ${errorCode}; ${causeName}: ${causeMessage}`);
    return Response.json(
      { error: 'No se pudieron cargar los datos de LigaPro desde Supabase.', errorCode },
      { status: 503, headers: { 'Cache-Control': 'no-store' } },
    );
  }
}

