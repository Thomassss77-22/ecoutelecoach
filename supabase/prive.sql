-- Écoute le Coach : site privé entre amis.
-- Seuls les comptes avec e-mail inscrits dans la table « members » lisent et écrivent les données partagées.
-- Les comptes anonymes (créés automatiquement par l'ancienne version du site) n'ont plus accès à rien.
--
-- AVANT de lancer ce script, dans le tableau de bord Supabase :
--   Authentication → Sign In / Providers : décocher « Allow anonymous sign-ins »
--   Authentication → Sign In / Providers : décocher « Allow new users to sign up »
--     (tu crées toi-même les comptes de tes amis : Authentication → Users → Add user)
--
-- À exécuter une fois : SQL Editor → New query → coller → Run. Relançable sans risque.
-- À exécuter APRÈS social.sql, partage.sql, board.sql et comments.sql.

-- 0. Voir qui existe (à lancer seul d'abord si tu veux vérifier) :
-- select id, email, is_anonymous, created_at from auth.users order by created_at;

-- 1. Liste des membres autorisés
create table if not exists public.members (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  added_at   timestamptz not null default now()
);
alter table public.members enable row level security;
drop policy if exists members_read on public.members;
create policy members_read on public.members for select to authenticated using (user_id = auth.uid());

-- Tous les comptes avec e-mail existants deviennent membres (retire ensuite ceux que tu ne veux pas garder).
insert into public.members (user_id)
  select id from auth.users where email is not null and coalesce(is_anonymous, false) = false
  on conflict do nothing;
-- Pour ajouter un ami plus tard, après avoir créé son compte :
-- insert into public.members (user_id) select id from auth.users where email = 'ami@exemple.fr' on conflict do nothing;

-- 2. Un membre = compte non anonyme présent dans la liste
create or replace function public.is_member() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false) = false
     and exists (select 1 from public.members m where m.user_id = auth.uid());
$$;

-- 3. Qui voit quoi : soi-même toujours ; un membre voit les autres membres (jamais les comptes hors liste)
create or replace function public.listed(uid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.members m where m.user_id = uid);
$$;
create or replace function public.can_see(owner uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select owner = auth.uid() or (public.is_member() and public.listed(owner));
$$;

-- 4. Règles de lecture et d'écriture, table par table
do $$
declare t text;
begin
  -- profils et activités
  if to_regclass('public.profiles') is not null then
    execute 'drop policy if exists profiles_read on public.profiles';
    execute 'drop policy if exists profiles_write on public.profiles';
    execute 'create policy profiles_read on public.profiles for select to authenticated using (public.can_see(user_id))';
    execute 'create policy profiles_write on public.profiles for insert to authenticated with check (auth.uid() = user_id and public.is_member())';
    -- couleur d'avatar : uniquement un code #rrggbb
    update public.profiles set color = null where color is not null and color !~ '^#[0-9a-fA-F]{6}$';
    if not exists (select 1 from pg_constraint where conname = 'profiles_color_hex') then
      execute 'alter table public.profiles add constraint profiles_color_hex check (color is null or color ~ ''^#[0-9a-fA-F]{6}$'')';
    end if;
  end if;
  if to_regclass('public.activities') is not null then
    execute 'drop policy if exists activities_read on public.activities';
    execute 'drop policy if exists activities_write on public.activities';
    execute 'create policy activities_read on public.activities for select to authenticated using (public.can_see(user_id))';
    execute 'create policy activities_write on public.activities for insert to authenticated with check (auth.uid() = user_id and public.is_member())';
  end if;
  if to_regclass('public.follows') is not null then
    execute 'drop policy if exists follows_read on public.follows';
    execute 'drop policy if exists follows_write on public.follows';
    execute 'create policy follows_read on public.follows for select to authenticated using (public.can_see(follower))';
    execute 'create policy follows_write on public.follows for insert to authenticated with check (auth.uid() = follower and public.is_member())';
  end if;
  if to_regclass('public.kudos') is not null then
    execute 'drop policy if exists kudos_read on public.kudos';
    execute 'drop policy if exists kudos_write on public.kudos';
    execute 'create policy kudos_read on public.kudos for select to authenticated using (public.can_see(user_id))';
    execute 'create policy kudos_write on public.kudos for insert to authenticated with check (auth.uid() = user_id and public.is_member() and exists (select 1 from public.activities a where a.id = activity_id and public.can_see(a.user_id)))';
  end if;
  if to_regclass('public.comments') is not null then
    execute 'drop policy if exists comments_read on public.comments';
    execute 'drop policy if exists comments_write on public.comments';
    execute 'create policy comments_read on public.comments for select to authenticated using (user_id = auth.uid() or (public.is_member() and public.listed(user_id)))';
    execute 'create policy comments_write on public.comments for insert to authenticated with check (auth.uid() = user_id and public.is_member() and exists (select 1 from public.activities a where a.id = activity_id and public.can_see(a.user_id)))';
  end if;
  if to_regclass('public.shares') is not null then
    execute 'drop policy if exists shares_read on public.shares';
    execute 'drop policy if exists shares_write on public.shares';
    execute 'create policy shares_read on public.shares for select to authenticated using (public.can_see(user_id))';
    execute 'create policy shares_write on public.shares for insert to authenticated with check (auth.uid() = user_id and public.is_member())';
  end if;
  if to_regclass('public.activity_details') is not null then
    execute 'drop policy if exists details_read on public.activity_details';
    execute 'drop policy if exists details_write on public.activity_details';
    execute 'create policy details_read on public.activity_details for select to authenticated using (public.can_see(user_id))';
    execute 'create policy details_write on public.activity_details for insert to authenticated with check (auth.uid() = user_id and public.is_member() and exists (select 1 from public.activities a where a.id = activity_details.id and a.user_id = auth.uid()))';
  end if;
  if to_regclass('public.board') is not null then
    execute 'drop policy if exists board_read on public.board';
    execute 'drop policy if exists board_insert on public.board';
    execute 'create policy board_read on public.board for select to authenticated using (public.can_see(user_id))';
    execute 'create policy board_insert on public.board for insert to authenticated with check (auth.uid() = user_id and public.is_member())';
  end if;
end $$;

-- 5. Les profils, sorties et points des comptes hors liste (anciens comptes anonymes) ne sont plus visibles :
--    rien n'est effacé, ils disparaissent seulement du fil, des profils et du classement.

-- 6. Contrôle : la table « coach » (sauvegarde de chaque compte) doit n'être lisible que par son propriétaire.
-- Si cette requête ne renvoie pas « auth.uid() = user_id » pour chaque ligne, lance supabase/coach.sql.
select policyname, cmd, roles, qual, with_check from pg_policies where tablename = 'coach';

-- 7. Quand tu as vérifié qu'aucun ami n'utilise encore un compte anonyme, tu peux les supprimer
--    (leurs sorties publiées partent avec eux) :
-- delete from auth.users where is_anonymous;
