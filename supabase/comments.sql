-- Commentaires sur les sorties d'Écoute le Coach.
-- À exécuter une fois dans Supabase : SQL Editor → New query → coller → Run.
-- Nécessite les tables de supabase/social.sql (activities, profiles, follows, fonction can_see).
create table if not exists public.comments (
  id          uuid primary key default gen_random_uuid(),
  activity_id text not null references public.activities(id) on delete cascade,
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  body        text not null check (char_length(btrim(body)) between 1 and 500),
  created_at  timestamptz not null default now()
);
create index if not exists comments_activity_idx on public.comments (activity_id, created_at);

alter table public.comments enable row level security;
drop policy if exists comments_read   on public.comments;
drop policy if exists comments_write  on public.comments;
drop policy if exists comments_delete on public.comments;
-- on lit les commentaires des sorties qu'on a le droit de voir
create policy comments_read on public.comments for select to authenticated
  using (exists (select 1 from public.activities a where a.id = activity_id and public.can_see(a.user_id)));
-- on commente en son nom, une sortie qu'on a le droit de voir
create policy comments_write on public.comments for insert to authenticated
  with check (auth.uid() = user_id and exists (select 1 from public.activities a where a.id = activity_id and public.can_see(a.user_id)));
-- on supprime ses propres commentaires, ou ceux laissés sur ses propres sorties
create policy comments_delete on public.comments for delete to authenticated
  using (auth.uid() = user_id or exists (select 1 from public.activities a where a.id = activity_id and a.user_id = auth.uid()));
