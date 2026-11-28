-- Écoute le Coach : sauvegarde de chaque compte (réglages, check-ins, sorties).
-- Contient des données de santé (VFC, FC de repos, sommeil, poids, douleur, maladie) : chacun ne lit et n'écrit que sa ligne.
-- À exécuter une fois : SQL Editor → New query → coller → Run. Relançable sans risque.
create table if not exists public.coach (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.coach enable row level security;

-- les anciennes règles, quel que soit leur nom, sont remplacées
do $$ declare r record; begin
  for r in select policyname from pg_policies where schemaname = 'public' and tablename = 'coach' loop
    execute format('drop policy if exists %I on public.coach', r.policyname);
  end loop;
end $$;

create policy coach_read   on public.coach for select to authenticated using (auth.uid() = user_id);
create policy coach_insert on public.coach for insert to authenticated with check (auth.uid() = user_id);
create policy coach_update on public.coach for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy coach_delete on public.coach for delete to authenticated using (auth.uid() = user_id);

-- aucun accès sans connexion
revoke all on public.coach from anon;
