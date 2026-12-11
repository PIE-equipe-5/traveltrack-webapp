-- Migration 004 — à exécuter dans le SQL editor de Supabase, APRÈS 003.
--
-- Rôles des utilisateurs :
--   user    joueur (rôle par défaut de tout nouveau compte)
--   editor  joueur + création de quêtes
--   admin   tous les droits (créer, modifier, supprimer les quêtes et leurs étapes)
--
-- Table public.user_roles : une ligne par utilisateur, avec son email et son rôle.
-- Elle s'affiche dans le Table Editor de Supabase, où l'on peut changer le rôle
-- de chacun directement.
--
-- Le rôle reste lu dans les App Metadata du compte (API Node, policy RLS, app
-- Flutter). Les deux sont synchronisés automatiquement :
--   - changer le rôle dans user_roles met à jour les App Metadata ;
--   - changer les App Metadata (Admin API) met à jour user_roles ;
--   - chaque nouveau compte reçoit le rôle 'user'.
--
-- Après un changement de rôle, l'utilisateur doit se reconnecter dans l'app pour
-- que l'interface en tienne compte (l'API, elle, le voit immédiatement).
--
-- Le script est rejouable et s'exécute dans une seule transaction : en cas
-- d'erreur, rien n'est modifié.

begin;

-- ============================================================================
-- 1. Table
-- ============================================================================

create table if not exists public.user_roles (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  email      text,
  role       text not null default 'user',
  updated_at timestamptz not null default now()
);

alter table public.user_roles drop constraint if exists user_roles_role_check;
alter table public.user_roles add constraint user_roles_role_check
  check (role in ('user', 'editor', 'admin'));

comment on table public.user_roles is
  'Rôle de chaque utilisateur. Modifiable ici : synchronisé avec les App Metadata du compte.';
comment on column public.user_roles.email is
  'Copie de l''email du compte, pour s''y retrouver. Ne pas modifier ici.';
comment on column public.user_roles.role is
  '''user'', ''editor'' (création de quêtes) ou ''admin'' (tous les droits).';

-- Aucune policy : seuls le dashboard et l'API (clé service role) y ont accès.
-- Un utilisateur ne peut donc pas changer son propre rôle.
alter table public.user_roles enable row level security;

-- ============================================================================
-- 2. Rôle par défaut des nouveaux comptes
-- ============================================================================

create or replace function public.set_default_role_on_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if coalesce(new.raw_app_meta_data ->> 'role', '') not in ('user', 'editor', 'admin') then
    new.raw_app_meta_data :=
      coalesce(new.raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('role', 'user');
  end if;
  return new;
end;
$$;

drop trigger if exists auth_users_set_default_role on auth.users;
create trigger auth_users_set_default_role
  before insert on auth.users
  for each row execute function public.set_default_role_on_new_auth_user();

-- ============================================================================
-- 3. Synchronisation compte → user_roles
-- ============================================================================

create or replace function public.sync_auth_user_to_user_roles()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.user_roles (user_id, email, role)
  values (new.id, new.email, new.raw_app_meta_data ->> 'role')
  on conflict (user_id) do update
    set email = excluded.email,
        role = excluded.role
    -- Sans changement réel, la ligne n'est pas touchée : évite que les deux
    -- synchronisations se relancent l'une l'autre.
    where public.user_roles.email is distinct from excluded.email
       or public.user_roles.role is distinct from excluded.role;
  return null;
end;
$$;

drop trigger if exists auth_users_sync_to_user_roles_on_insert on auth.users;
create trigger auth_users_sync_to_user_roles_on_insert
  after insert on auth.users
  for each row execute function public.sync_auth_user_to_user_roles();

-- Seulement quand le rôle ou l'email change (pas à chaque connexion).
drop trigger if exists auth_users_sync_to_user_roles_on_update on auth.users;
create trigger auth_users_sync_to_user_roles_on_update
  after update on auth.users
  for each row
  when (
    old.raw_app_meta_data ->> 'role' is distinct from new.raw_app_meta_data ->> 'role'
    or old.email is distinct from new.email
  )
  execute function public.sync_auth_user_to_user_roles();

-- ============================================================================
-- 4. Synchronisation user_roles → compte
-- ============================================================================

create or replace function public.touch_user_roles_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists user_roles_touch_updated_at on public.user_roles;
create trigger user_roles_touch_updated_at
  before update on public.user_roles
  for each row execute function public.touch_user_roles_updated_at();

create or replace function public.sync_user_role_to_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update auth.users
    set raw_app_meta_data =
      coalesce(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('role', new.role)
    where id = new.user_id
      and raw_app_meta_data ->> 'role' is distinct from new.role;
  return null;
end;
$$;

-- AFTER et non BEFORE : la ligne est déjà enregistrée quand la synchronisation
-- inverse se déclenche, qui n'a alors plus rien à modifier.
drop trigger if exists user_roles_sync_to_auth_user on public.user_roles;
create trigger user_roles_sync_to_auth_user
  after insert or update of role on public.user_roles
  for each row execute function public.sync_user_role_to_auth_user();

-- Fonctions réservées aux triggers.
revoke execute on function public.set_default_role_on_new_auth_user() from public, anon, authenticated;
revoke execute on function public.sync_auth_user_to_user_roles() from public, anon, authenticated;
revoke execute on function public.touch_user_roles_updated_at() from public, anon, authenticated;
revoke execute on function public.sync_user_role_to_auth_user() from public, anon, authenticated;

-- ============================================================================
-- 5. Comptes existants : rôle actuel conservé, 'user' sinon
-- ============================================================================

insert into public.user_roles (user_id, email, role)
select
  auth_user.id,
  auth_user.email,
  case
    when auth_user.raw_app_meta_data ->> 'role' in ('user', 'editor', 'admin')
      then auth_user.raw_app_meta_data ->> 'role'
    else 'user'
  end
from auth.users auth_user
on conflict (user_id) do nothing;

-- ============================================================================
-- 6. Création de quêtes depuis l'app : admins et éditeurs
-- ============================================================================
-- Remplace la policy de quests_admin_insert.sql (réservée aux admins).

grant insert on public.quests to authenticated;

drop policy if exists "Admins can create quests" on public.quests;
drop policy if exists "Admins and editors can create quests" on public.quests;
create policy "Admins and editors can create quests"
  on public.quests for insert to authenticated
  with check ((auth.jwt() -> 'app_metadata' ->> 'role') in ('admin', 'editor'));

commit;
