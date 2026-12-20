-- Migration 005 — à exécuter dans le SQL editor de Supabase, APRÈS 004.
--
-- Progression GPS des quêtes, appelée directement par l'app Flutter (RPC) :
--   get_quest_progress(quest)        quête + étapes + statut du joueur connecté
--   verify_quest_location(quest, …)  valide l'étape suivante (ou la quête sans
--                                    étapes) si le joueur est dans le rayon
--
-- Les tables de progression n'ont aucune policy RLS : ces fonctions
-- (security definer) sont le seul accès possible depuis l'app, et ne
-- travaillent que sur les lignes du joueur connecté (auth.uid()).
--
-- Attention : elles lisent quests sans appliquer sa RLS. C'est voulu tant que
-- toutes les quêtes sont lisibles par tous les utilisateurs connectés ; à
-- revoir si des quêtes privées apparaissent.
--
-- Le script est rejouable et s'exécute dans une seule transaction.
begin;

create or replace function public.get_quest_progress(target_quest_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := auth.uid();
  result jsonb;
begin
  if current_user_id is null then
    raise exception 'session_expired' using errcode = 'P1007';
  end if;

  select jsonb_build_object(
    'id', quest.id,
    'title', quest.title,
    'category', quest.category,
    'description', quest.description,
    'xp', quest.xp,
    'image_url', quest.image_url,
    'lat', quest.lat,
    'lng', quest.lng,
    'start_address', quest.start_address,
    'validation_radius_meters', quest.validation_radius_meters,
    'steps', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', step.id,
          'step_number', step.step_number,
          'title', step.title,
          'description', step.description,
          'lat', step.lat,
          'lng', step.lng,
          'validation_radius_meters', step.validation_radius_meters,
          'is_completed', exists (
            select 1 from public.quest_step_completions completion
            where completion.user_id = current_user_id
              and completion.quest_id = quest.id
              and completion.step_id = step.id
          )
        ) order by step.step_number
      )
      from public.quest_steps step where step.quest_id = quest.id
    ), '[]'::jsonb),
    'status', coalesce(
      (select completion.status from public.quest_completions completion
       where completion.user_id = current_user_id and completion.quest_id = quest.id),
      case when exists (
        select 1 from public.quest_step_completions completion
        where completion.user_id = current_user_id and completion.quest_id = quest.id
      ) then 'in_progress' else 'available' end
    )
  ) into result
  from public.quests quest where quest.id = target_quest_id;

  if result is null then
    raise exception 'quest_not_found' using errcode = 'P1002';
  end if;
  return result;
end;
$$;

create or replace function public.verify_quest_location(
  target_quest_id uuid,
  target_step_id uuid,
  user_latitude double precision,
  user_longitude double precision
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := auth.uid();
  quest public.quests%rowtype;
  target_step public.quest_steps%rowtype;
  next_step_id uuid;
  point_lat double precision;
  point_lng double precision;
  radius_meters integer;
  distance_meters double precision;
  all_steps_completed boolean;
begin
  if current_user_id is null then
    raise exception 'session_expired' using errcode = 'P1007';
  end if;
  if not coalesce(user_latitude between -90 and 90, false)
     or not coalesce(user_longitude between -180 and 180, false) then
    raise exception 'invalid_location' using errcode = 'P1001';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(current_user_id::text || ':' || target_quest_id::text, 0));
  select * into quest from public.quests where id = target_quest_id for share;
  if not found then
    raise exception 'quest_not_found' using errcode = 'P1002';
  end if;
  if exists (
    select 1 from public.quest_completions
    where user_id = current_user_id and quest_id = target_quest_id and status = 'completed'
  ) then
    return;
  end if;

  if target_step_id is not null then
    select * into target_step from public.quest_steps
    where id = target_step_id and quest_id = target_quest_id;
    if not found then
      raise exception 'step_not_found' using errcode = 'P1003';
    end if;

    select step.id into next_step_id
    from public.quest_steps step
    where step.quest_id = target_quest_id
      and not exists (
        select 1 from public.quest_step_completions completion
        where completion.user_id = current_user_id
          and completion.quest_id = target_quest_id
          and completion.step_id = step.id
      )
    order by step.step_number limit 1;
    if next_step_id is not null and exists (
      select 1 from public.quest_step_completions completion
      where completion.user_id = current_user_id
        and completion.quest_id = target_quest_id
        and completion.step_id = target_step_id
    ) then
      return;
    end if;
    if next_step_id is not null and next_step_id <> target_step_id then
      raise exception 'step_out_of_order' using errcode = 'P1004';
    end if;

    point_lat := target_step.lat;
    point_lng := target_step.lng;
    radius_meters := target_step.validation_radius_meters;
  else
    if exists (select 1 from public.quest_steps where quest_id = target_quest_id) then
      raise exception 'step_required' using errcode = 'P1005';
    end if;
    point_lat := quest.lat;
    point_lng := quest.lng;
    radius_meters := quest.validation_radius_meters;
  end if;

  distance_meters := 2 * 6371000 * asin(sqrt(least(1.0,
    power(sin(radians(point_lat - user_latitude) / 2), 2) +
    cos(radians(user_latitude)) * cos(radians(point_lat)) *
    power(sin(radians(point_lng - user_longitude) / 2), 2)
  )));
  if distance_meters > radius_meters then
    raise exception 'location_too_far' using errcode = 'P1006';
  end if;

  if target_step_id is not null then
    insert into public.quest_step_completions (
      user_id, quest_id, step_id, location_distance_meters
    ) values (
      current_user_id, target_quest_id, target_step_id, distance_meters
    ) on conflict (user_id, step_id) do nothing;

    select not exists (
      select 1 from public.quest_steps step
      where step.quest_id = target_quest_id
        and not exists (
          select 1 from public.quest_step_completions completion
          where completion.user_id = current_user_id
            and completion.quest_id = target_quest_id
            and completion.step_id = step.id
        )
    ) into all_steps_completed;
    if not all_steps_completed then return; end if;
  end if;

  insert into public.quest_completions (
    user_id, quest_id, status, location_distance_meters, updated_at
  ) values (
    current_user_id, target_quest_id, 'location_verified', distance_meters, now()
  )
  on conflict (user_id, quest_id) do update
    set status = excluded.status,
        location_distance_meters = excluded.location_distance_meters,
        updated_at = excluded.updated_at
    where public.quest_completions.status <> 'completed';
end;
$$;

revoke all on function public.get_quest_progress(uuid) from public, anon, authenticated;
revoke all on function public.verify_quest_location(uuid, uuid, double precision, double precision)
  from public, anon, authenticated;
grant execute on function public.get_quest_progress(uuid) to authenticated;
grant execute on function public.verify_quest_location(uuid, uuid, double precision, double precision)
  to authenticated;

commit;
