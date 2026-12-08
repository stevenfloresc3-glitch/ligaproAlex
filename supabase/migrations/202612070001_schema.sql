-- LigaPro schema baseline for Supabase. Generated from Neon catalog metadata supplied by the project owner.
-- Auth migration: Supabase Auth owns credentials. The legacy users.password column is intentionally excluded.
-- Existing users must sign up again; user IDs in app_user_profiles/app_user_roles are Supabase Auth UUIDs.
BEGIN;

DO $$ BEGIN CREATE TYPE public.user_role AS ENUM ('admin', 'comisario', 'delegado', 'arbitro', 'publico'); EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE TABLE IF NOT EXISTS public."app_user_profiles" (
  "user_id" uuid NOT NULL,
  "display_name" character varying(60),
  "avatar_id" text NOT NULL DEFAULT 'ball'::text,
  "favorite_club_id" uuid,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT app_user_profiles_auth_user_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS public."app_user_roles" (
  "user_id" uuid NOT NULL,
  "role" text NOT NULL DEFAULT 'publico'::text,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT app_user_roles_auth_user_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS public."audit_log" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "table" text NOT NULL,
  "record_id" uuid NOT NULL,
  "action" text NOT NULL,
  "old_value" jsonb,
  "new_value" jsonb,
  "user_id" uuid,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."club_tournaments" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "club_id" uuid NOT NULL,
  "tournament_id" uuid NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."clubs" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "name" text NOT NULL,
  "short_name" character varying(5) NOT NULL,
  "logo_url" text,
  "is_affiliate" boolean NOT NULL DEFAULT false,
  "home_stadium_id" uuid,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."competition_rules" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "tournament_id" uuid NOT NULL,
  "key" text NOT NULL,
  "value" jsonb NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."draws" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "phase_id" uuid NOT NULL,
  "club_ids" uuid[] NOT NULL,
  "result" jsonb NOT NULL,
  "evidence_url" text NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."fines" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "club_id" uuid NOT NULL,
  "match_id" uuid,
  "concept" text NOT NULL,
  "amount" numeric(10,2) NOT NULL,
  "status" text NOT NULL DEFAULT 'pendiente'::text,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."kits" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "club_id" uuid NOT NULL,
  "type" text NOT NULL,
  "colors" jsonb NOT NULL DEFAULT '[]'::jsonb,
  "effective_from" date,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."lineups" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "match_id" uuid NOT NULL,
  "club_id" uuid NOT NULL,
  "person_id" uuid NOT NULL,
  "is_starter" boolean NOT NULL DEFAULT false,
  "confirmed_at" timestamp with time zone,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."match_events" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "match_id" uuid NOT NULL,
  "type" text NOT NULL,
  "person_id" uuid,
  "club_id" uuid,
  "minute" integer NOT NULL,
  "detail" jsonb NOT NULL DEFAULT '{}'::jsonb,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."match_officials" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "match_id" uuid NOT NULL,
  "official_user_id" uuid,
  "name" text NOT NULL,
  "role" text NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."matches" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "round_id" uuid NOT NULL,
  "home_club_id" uuid NOT NULL,
  "away_club_id" uuid NOT NULL,
  "kickoff_at" timestamp with time zone,
  "stadium_id" uuid,
  "status" text NOT NULL DEFAULT 'programado'::text,
  "home_goals" integer NOT NULL DEFAULT 0,
  "away_goals" integer NOT NULL DEFAULT 0,
  "forfeit" boolean NOT NULL DEFAULT false,
  "forfeit_winner_club_id" uuid,
  "schedule_note" text,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."people" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "full_name" text NOT NULL,
  "nickname" text,
  "role" text NOT NULL,
  "club_id" uuid NOT NULL,
  "shirt_number" integer,
  "status" text NOT NULL DEFAULT 'habilitado'::text,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."phases" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "tournament_id" uuid NOT NULL,
  "type" text NOT NULL,
  "order" integer NOT NULL,
  "status" text NOT NULL DEFAULT 'pendiente'::text,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."predictions" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "user_identifier" text NOT NULL,
  "match_id" uuid NOT NULL,
  "predicted_home_goals" integer NOT NULL,
  "predicted_away_goals" integer NOT NULL,
  "points_earned" integer NOT NULL DEFAULT 0,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  "user_id" uuid
);

CREATE TABLE IF NOT EXISTS public."rounds" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "phase_id" uuid NOT NULL,
  "number" integer NOT NULL,
  "is_unified_schedule" boolean NOT NULL DEFAULT false,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."seasons" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "year" integer NOT NULL,
  "name" text NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."stadiums" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "name" text NOT NULL,
  "city" text NOT NULL,
  "surface" text NOT NULL DEFAULT 'cesped_natural'::text,
  "capacity" integer,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."suspensions" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "person_id" uuid NOT NULL,
  "tournament_id" uuid NOT NULL,
  "reason" text NOT NULL,
  "from_match_id" uuid,
  "matches_remaining" integer NOT NULL DEFAULT 1,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."tournaments" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "season_id" uuid NOT NULL,
  "series" text NOT NULL,
  "teams_count" integer NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."user_roles" (
  "id" uuid NOT NULL DEFAULT gen_random_uuid(),
  "user_id" uuid NOT NULL,
  "role" user_role NOT NULL,
  "club_id" uuid,
  "is_primary" boolean NOT NULL DEFAULT false,
  "assigned_by" uuid,
  "assigned_at" timestamp with time zone NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public."users" (
  "id" uuid NOT NULL,
  "email" text NOT NULL,
  "full_name" text NOT NULL,
  "phone" text,
  "avatar_url" text,
  "is_active" boolean NOT NULL DEFAULT true,
  "last_login_at" timestamp with time zone,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT users_auth_user_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE public."app_user_profiles" ADD CONSTRAINT "migration_constraint_1" CHECK ((avatar_id = ANY (ARRAY['ball'::text, 'lion'::text, 'eagle'::text, 'glove'::text, 'star'::text, 'fire'::text])));
ALTER TABLE public."predictions" ADD CONSTRAINT "migration_constraint_70" CHECK ((predicted_home_goals >= 0));
ALTER TABLE public."match_events" ADD CONSTRAINT "migration_constraint_41" CHECK ((type = ANY (ARRAY['gol'::text, 'amarilla'::text, 'roja'::text, 'sustitucion'::text, 'incidente'::text])));
ALTER TABLE public."match_officials" ADD CONSTRAINT "migration_constraint_45" CHECK ((role = ANY (ARRAY['arbitro'::text, 'comisario'::text, 'delegado'::text])));
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_46" CHECK ((home_club_id <> away_club_id));
ALTER TABLE public."kits" ADD CONSTRAINT "migration_constraint_30" CHECK ((type = ANY (ARRAY['principal'::text, 'alterno'::text])));
ALTER TABLE public."stadiums" ADD CONSTRAINT "migration_constraint_79" CHECK (((capacity IS NULL) OR (capacity >= 0)));
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_48" CHECK ((away_goals >= 0));
ALTER TABLE public."fines" ADD CONSTRAINT "migration_constraint_26" CHECK ((status = ANY (ARRAY['pendiente'::text, 'pagada'::text, 'anulada'::text])));
ALTER TABLE public."tournaments" ADD CONSTRAINT "migration_constraint_89" CHECK ((series = ANY (ARRAY['A'::text, 'B'::text])));
ALTER TABLE public."tournaments" ADD CONSTRAINT "migration_constraint_90" CHECK ((teams_count > 0));
ALTER TABLE public."fines" ADD CONSTRAINT "migration_constraint_22" CHECK ((amount >= (0)::numeric));
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_51" CHECK ((home_goals >= 0));
ALTER TABLE public."match_events" ADD CONSTRAINT "migration_constraint_38" CHECK (((minute >= 0) AND (minute <= 130)));
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_55" CHECK ((status = ANY (ARRAY['programado'::text, 'en_curso'::text, 'finalizado'::text, 'suspendido'::text, 'reprogramado'::text, 'perdido_reglamento'::text])));
ALTER TABLE public."suspensions" ADD CONSTRAINT "migration_constraint_82" CHECK ((matches_remaining >= 0));
ALTER TABLE public."predictions" ADD CONSTRAINT "migration_constraint_69" CHECK ((predicted_away_goals >= 0));
ALTER TABLE public."people" ADD CONSTRAINT "migration_constraint_59" CHECK ((role = ANY (ARRAY['player'::text, 'coach'::text, 'doctor'::text, 'staff'::text])));
ALTER TABLE public."people" ADD CONSTRAINT "migration_constraint_60" CHECK (((shirt_number IS NULL) OR ((shirt_number >= 1) AND (shirt_number <= 99))));
ALTER TABLE public."people" ADD CONSTRAINT "migration_constraint_61" CHECK ((status = ANY (ARRAY['habilitado'::text, 'inhabilitado'::text])));
ALTER TABLE public."phases" ADD CONSTRAINT "migration_constraint_63" CHECK ((status = ANY (ARRAY['pendiente'::text, 'en_curso'::text, 'cerrada'::text])));
ALTER TABLE public."rounds" ADD CONSTRAINT "migration_constraint_73" CHECK ((number > 0));
ALTER TABLE public."people" ADD CONSTRAINT "migration_constraint_56" CHECK ((((role = 'player'::text) AND (shirt_number IS NOT NULL)) OR (role <> 'player'::text)));
ALTER TABLE public."phases" ADD CONSTRAINT "migration_constraint_66" CHECK ((type = ANY (ARRAY['fase_1'::text, 'fase_2'::text, 'final'::text, 'clasificacion'::text])));
ALTER TABLE public."audit_log" ADD CONSTRAINT "migration_constraint_6" CHECK ((action = ANY (ARRAY['INSERT'::text, 'UPDATE'::text, 'DELETE'::text])));
ALTER TABLE public."app_user_roles" ADD CONSTRAINT "migration_constraint_5" CHECK ((role = ANY (ARRAY['publico'::text, 'delegado'::text, 'comisario'::text, 'admin'::text])));
ALTER TABLE public."rounds" ADD CONSTRAINT "migration_constraint_75" UNIQUE (phase_id, number);
ALTER TABLE public."match_events" ADD CONSTRAINT "migration_constraint_40" PRIMARY KEY (id);
ALTER TABLE public."predictions" ADD CONSTRAINT "migration_constraint_68" PRIMARY KEY (id);
ALTER TABLE public."stadiums" ADD CONSTRAINT "migration_constraint_80" PRIMARY KEY (id);
ALTER TABLE public."match_officials" ADD CONSTRAINT "migration_constraint_44" PRIMARY KEY (id);
ALTER TABLE public."phases" ADD CONSTRAINT "migration_constraint_65" UNIQUE (tournament_id, "order");
ALTER TABLE public."users" ADD CONSTRAINT "migration_constraint_98" PRIMARY KEY (id);
ALTER TABLE public."phases" ADD CONSTRAINT "migration_constraint_62" PRIMARY KEY (id);
ALTER TABLE public."people" ADD CONSTRAINT "migration_constraint_58" PRIMARY KEY (id);
ALTER TABLE public."seasons" ADD CONSTRAINT "migration_constraint_77" PRIMARY KEY (id);
ALTER TABLE public."rounds" ADD CONSTRAINT "migration_constraint_76" PRIMARY KEY (id);
ALTER TABLE public."seasons" ADD CONSTRAINT "migration_constraint_78" UNIQUE (year);
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_52" PRIMARY KEY (id);
ALTER TABLE public."suspensions" ADD CONSTRAINT "migration_constraint_84" PRIMARY KEY (id);
ALTER TABLE public."lineups" ADD CONSTRAINT "migration_constraint_35" PRIMARY KEY (id);
ALTER TABLE public."users" ADD CONSTRAINT "migration_constraint_97" UNIQUE (email);
ALTER TABLE public."app_user_profiles" ADD CONSTRAINT "migration_constraint_3" PRIMARY KEY (user_id);
ALTER TABLE public."app_user_roles" ADD CONSTRAINT "migration_constraint_4" PRIMARY KEY (user_id);
ALTER TABLE public."audit_log" ADD CONSTRAINT "migration_constraint_7" PRIMARY KEY (id);
ALTER TABLE public."user_roles" ADD CONSTRAINT "migration_constraint_96" PRIMARY KEY (id);
ALTER TABLE public."club_tournaments" ADD CONSTRAINT "migration_constraint_10" UNIQUE (club_id, tournament_id);
ALTER TABLE public."club_tournaments" ADD CONSTRAINT "migration_constraint_11" PRIMARY KEY (id);
ALTER TABLE public."user_roles" ADD CONSTRAINT "migration_constraint_94" UNIQUE (user_id, role, club_id);
ALTER TABLE public."clubs" ADD CONSTRAINT "migration_constraint_14" UNIQUE (name);
ALTER TABLE public."clubs" ADD CONSTRAINT "migration_constraint_15" PRIMARY KEY (id);
ALTER TABLE public."competition_rules" ADD CONSTRAINT "migration_constraint_17" PRIMARY KEY (id);
ALTER TABLE public."clubs" ADD CONSTRAINT "migration_constraint_16" UNIQUE (short_name);
ALTER TABLE public."kits" ADD CONSTRAINT "migration_constraint_29" PRIMARY KEY (id);
ALTER TABLE public."lineups" ADD CONSTRAINT "migration_constraint_33" UNIQUE (match_id, person_id);
ALTER TABLE public."tournaments" ADD CONSTRAINT "migration_constraint_86" PRIMARY KEY (id);
ALTER TABLE public."competition_rules" ADD CONSTRAINT "migration_constraint_19" UNIQUE (tournament_id, key);
ALTER TABLE public."kits" ADD CONSTRAINT "migration_constraint_28" UNIQUE (club_id, type);
ALTER TABLE public."tournaments" ADD CONSTRAINT "migration_constraint_88" UNIQUE (season_id, series);
ALTER TABLE public."predictions" ADD CONSTRAINT "migration_constraint_72" UNIQUE (user_identifier, match_id);
ALTER TABLE public."fines" ADD CONSTRAINT "migration_constraint_25" PRIMARY KEY (id);
ALTER TABLE public."draws" ADD CONSTRAINT "migration_constraint_21" PRIMARY KEY (id);
ALTER TABLE public."user_roles" ADD CONSTRAINT "migration_constraint_95" FOREIGN KEY (assigned_by) REFERENCES users(id);
ALTER TABLE public."rounds" ADD CONSTRAINT "migration_constraint_74" FOREIGN KEY (phase_id) REFERENCES phases(id) ON DELETE CASCADE;
ALTER TABLE public."tournaments" ADD CONSTRAINT "migration_constraint_87" FOREIGN KEY (season_id) REFERENCES seasons(id) ON DELETE CASCADE;
ALTER TABLE public."suspensions" ADD CONSTRAINT "migration_constraint_83" FOREIGN KEY (person_id) REFERENCES people(id) ON DELETE CASCADE;
ALTER TABLE public."user_roles" ADD CONSTRAINT "migration_constraint_91" FOREIGN KEY (assigned_by) REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE public."suspensions" ADD CONSTRAINT "migration_constraint_85" FOREIGN KEY (tournament_id) REFERENCES tournaments(id) ON DELETE CASCADE;
ALTER TABLE public."suspensions" ADD CONSTRAINT "migration_constraint_81" FOREIGN KEY (from_match_id) REFERENCES matches(id) ON DELETE SET NULL;
ALTER TABLE public."user_roles" ADD CONSTRAINT "migration_constraint_93" FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE;
ALTER TABLE public."user_roles" ADD CONSTRAINT "migration_constraint_92" FOREIGN KEY (club_id) REFERENCES clubs(id) ON DELETE SET NULL;
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_50" FOREIGN KEY (home_club_id) REFERENCES clubs(id);
ALTER TABLE public."predictions" ADD CONSTRAINT "migration_constraint_67" FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE;
ALTER TABLE public."app_user_profiles" ADD CONSTRAINT "migration_constraint_2" FOREIGN KEY (favorite_club_id) REFERENCES clubs(id) ON DELETE SET NULL;
ALTER TABLE public."audit_log" ADD CONSTRAINT "migration_constraint_8" FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE public."club_tournaments" ADD CONSTRAINT "migration_constraint_9" FOREIGN KEY (club_id) REFERENCES clubs(id) ON DELETE CASCADE;
ALTER TABLE public."club_tournaments" ADD CONSTRAINT "migration_constraint_12" FOREIGN KEY (tournament_id) REFERENCES tournaments(id) ON DELETE CASCADE;
ALTER TABLE public."clubs" ADD CONSTRAINT "migration_constraint_13" FOREIGN KEY (home_stadium_id) REFERENCES stadiums(id) ON DELETE SET NULL;
ALTER TABLE public."competition_rules" ADD CONSTRAINT "migration_constraint_18" FOREIGN KEY (tournament_id) REFERENCES tournaments(id) ON DELETE CASCADE;
ALTER TABLE public."draws" ADD CONSTRAINT "migration_constraint_20" FOREIGN KEY (phase_id) REFERENCES phases(id) ON DELETE CASCADE;
ALTER TABLE public."fines" ADD CONSTRAINT "migration_constraint_23" FOREIGN KEY (club_id) REFERENCES clubs(id) ON DELETE CASCADE;
ALTER TABLE public."fines" ADD CONSTRAINT "migration_constraint_24" FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE SET NULL;
ALTER TABLE public."kits" ADD CONSTRAINT "migration_constraint_27" FOREIGN KEY (club_id) REFERENCES clubs(id) ON DELETE CASCADE;
ALTER TABLE public."lineups" ADD CONSTRAINT "migration_constraint_31" FOREIGN KEY (club_id) REFERENCES clubs(id) ON DELETE CASCADE;
ALTER TABLE public."predictions" ADD CONSTRAINT "migration_constraint_71" FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE;
ALTER TABLE public."lineups" ADD CONSTRAINT "migration_constraint_32" FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE;
ALTER TABLE public."match_events" ADD CONSTRAINT "migration_constraint_36" FOREIGN KEY (club_id) REFERENCES clubs(id) ON DELETE SET NULL;
ALTER TABLE public."match_events" ADD CONSTRAINT "migration_constraint_37" FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE;
ALTER TABLE public."match_events" ADD CONSTRAINT "migration_constraint_39" FOREIGN KEY (person_id) REFERENCES people(id) ON DELETE SET NULL;
ALTER TABLE public."match_officials" ADD CONSTRAINT "migration_constraint_42" FOREIGN KEY (official_user_id) REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE public."match_officials" ADD CONSTRAINT "migration_constraint_43" FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE;
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_47" FOREIGN KEY (away_club_id) REFERENCES clubs(id);
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_49" FOREIGN KEY (forfeit_winner_club_id) REFERENCES clubs(id);
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_53" FOREIGN KEY (round_id) REFERENCES rounds(id) ON DELETE CASCADE;
ALTER TABLE public."matches" ADD CONSTRAINT "migration_constraint_54" FOREIGN KEY (stadium_id) REFERENCES stadiums(id);
ALTER TABLE public."people" ADD CONSTRAINT "migration_constraint_57" FOREIGN KEY (club_id) REFERENCES clubs(id) ON DELETE CASCADE;
ALTER TABLE public."phases" ADD CONSTRAINT "migration_constraint_64" FOREIGN KEY (tournament_id) REFERENCES tournaments(id) ON DELETE CASCADE;
ALTER TABLE public."lineups" ADD CONSTRAINT "migration_constraint_34" FOREIGN KEY (person_id) REFERENCES people(id) ON DELETE CASCADE;

CREATE OR REPLACE VIEW public.v_standings_phase AS
WITH finished_matches AS (
         SELECT r.phase_id,
            p.tournament_id,
            m.home_club_id AS club_id,
            m.away_club_id AS opponent_id,
            true AS is_home,
            m.home_goals AS gf,
            m.away_goals AS gc
           FROM ((matches m
             JOIN rounds r ON ((r.id = m.round_id)))
             JOIN phases p ON ((p.id = r.phase_id)))
          WHERE (m.status = ANY (ARRAY['finalizado'::text, 'perdido_reglamento'::text]))
        UNION ALL
         SELECT r.phase_id,
            p.tournament_id,
            m.away_club_id AS club_id,
            m.home_club_id AS opponent_id,
            false AS is_home,
            m.away_goals AS gf,
            m.home_goals AS gc
           FROM ((matches m
             JOIN rounds r ON ((r.id = m.round_id)))
             JOIN phases p ON ((p.id = r.phase_id)))
          WHERE (m.status = ANY (ARRAY['finalizado'::text, 'perdido_reglamento'::text]))
        ), phase_clubs AS (
         SELECT p.id AS phase_id,
            p.tournament_id,
            ct.club_id
           FROM (phases p
             JOIN club_tournaments ct ON ((ct.tournament_id = p.tournament_id)))
        ), aggregated AS (
         SELECT pc.phase_id,
            pc.tournament_id,
            pc.club_id,
            c.name AS club_name,
            c.short_name,
            c.logo_url,
            c.is_affiliate,
            (count(fm.club_id))::integer AS pj,
            (count(*) FILTER (WHERE (fm.gf > fm.gc)))::integer AS pg,
            (count(*) FILTER (WHERE (fm.gf = fm.gc)))::integer AS pe,
            (count(*) FILTER (WHERE (fm.gf < fm.gc)))::integer AS pp,
            (COALESCE(sum(fm.gf), (0)::bigint))::integer AS gf,
            (COALESCE(sum(fm.gc), (0)::bigint))::integer AS gc,
            ((COALESCE(sum(fm.gf), (0)::bigint) - COALESCE(sum(fm.gc), (0)::bigint)))::integer AS dg,
            (COALESCE(sum(
                CASE
                    WHEN (fm.gf > fm.gc) THEN 3
                    WHEN (fm.gf = fm.gc) THEN 1
                    ELSE 0
                END), (0)::bigint))::integer AS pts
           FROM ((phase_clubs pc
             JOIN clubs c ON ((c.id = pc.club_id)))
             LEFT JOIN finished_matches fm ON (((fm.phase_id = pc.phase_id) AND (fm.club_id = pc.club_id))))
          GROUP BY pc.phase_id, pc.tournament_id, pc.club_id, c.name, c.short_name, c.logo_url, c.is_affiliate
        )
 SELECT (row_number() OVER (PARTITION BY phase_id ORDER BY pts DESC, dg DESC, gf DESC, club_name))::integer AS "position",
    phase_id,
    tournament_id,
    club_id,
    club_name,
    short_name,
    logo_url,
    is_affiliate,
    pj,
    pg,
    pe,
    pp,
    gf,
    gc,
    dg,
    pts
   FROM aggregated;
;

CREATE OR REPLACE VIEW public.v_standings_cumulative AS
WITH valid_phases AS (
         SELECT phases.id,
            phases.tournament_id
           FROM phases
          WHERE (phases.type = ANY (ARRAY['fase_1'::text, 'fase_2'::text, 'clasificacion'::text]))
        ), aggregated AS (
         SELECT sp.tournament_id,
            sp.club_id,
            sp.club_name,
            sp.short_name,
            sp.logo_url,
            sp.is_affiliate,
            (sum(sp.pj))::integer AS pj,
            (sum(sp.pg))::integer AS pg,
            (sum(sp.pe))::integer AS pe,
            (sum(sp.pp))::integer AS pp,
            (sum(sp.gf))::integer AS gf,
            (sum(sp.gc))::integer AS gc,
            (sum(sp.dg))::integer AS dg,
            (sum(sp.pts))::integer AS pts
           FROM (v_standings_phase sp
             JOIN valid_phases vp ON ((vp.id = sp.phase_id)))
          GROUP BY sp.tournament_id, sp.club_id, sp.club_name, sp.short_name, sp.logo_url, sp.is_affiliate
        )
 SELECT (row_number() OVER (PARTITION BY tournament_id ORDER BY pts DESC, dg DESC, gf DESC, club_name))::integer AS "position",
    tournament_id,
    club_id,
    club_name,
    short_name,
    logo_url,
    is_affiliate,
    pj,
    pg,
    pe,
    pp,
    gf,
    gc,
    dg,
    pts
   FROM aggregated;
;

CREATE OR REPLACE FUNCTION public.sync_auth_user_profile() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.users (id, email, full_name)
  VALUES (NEW.id, NEW.email, COALESCE(NULLIF(NEW.raw_user_meta_data->>'name', ''), split_part(NEW.email, '@', 1)))
  ON CONFLICT (id) DO UPDATE SET email = EXCLUDED.email, full_name = EXCLUDED.full_name, updated_at = now();
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS on_auth_user_created_sync_profile ON auth.users;
CREATE TRIGGER on_auth_user_created_sync_profile AFTER INSERT OR UPDATE OF email, raw_user_meta_data ON auth.users FOR EACH ROW EXECUTE FUNCTION public.sync_auth_user_profile();

ALTER TABLE public."app_user_profiles" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."app_user_roles" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."audit_log" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."club_tournaments" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."clubs" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."competition_rules" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."draws" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."fines" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."kits" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."lineups" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."match_events" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."match_officials" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."matches" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."people" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."phases" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."predictions" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."rounds" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."seasons" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."stadiums" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."suspensions" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."tournaments" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."user_roles" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."users" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
COMMIT;
