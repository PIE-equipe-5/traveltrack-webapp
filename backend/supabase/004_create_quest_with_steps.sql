-- À appliquer après création des tables quests et quest_steps.
-- La fonction vérifie le rôle dans le JWT et enregistre le tout atomiquement.
create or replace function public.create_quest_with_steps(
  quest_input jsonb,
  step_inputs jsonb
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  created_quest_id uuid;
begin
  if auth.uid() is null or
     (auth.jwt() -> 'app_metadata' ->> 'role') is distinct from 'admin' then
    raise exception 'admin_required' using errcode = '42501';
  end if;

  if jsonb_typeof(quest_input) is distinct from 'object' or
     jsonb_typeof(step_inputs) is distinct from 'array' then
    raise exception 'invalid_quest_input' using errcode = '22023';
  end if;
  if jsonb_array_length(step_inputs) > 5 then
    raise exception 'too_many_quest_steps' using errcode = '22023';
  end if;

  insert into public.quests (
    title, category, description, xp, image_url, lat, lng,
    start_address, validation_radius_meters
  ) values (
    quest_input ->> 'title',
    quest_input ->> 'category',
    quest_input ->> 'description',
    (quest_input ->> 'xp')::integer,
    quest_input ->> 'image_url',
    (quest_input ->> 'lat')::double precision,
    (quest_input ->> 'lng')::double precision,
    quest_input ->> 'start_address',
    (quest_input ->> 'validation_radius_meters')::integer
  ) returning id into created_quest_id;

  insert into public.quest_steps (
    quest_id, step_number, title, description, lat, lng,
    validation_radius_meters
  )
  select created_quest_id, step.position::integer,
    btrim(step.value ->> 'title'), btrim(step.value ->> 'description'),
    (step.value ->> 'lat')::double precision,
    (step.value ->> 'lng')::double precision,
    coalesce((step.value ->> 'validation_radius_meters')::integer, 100)
  from jsonb_array_elements(step_inputs) with ordinality as step(value, position);

  return created_quest_id;
end;
$$;

revoke all on function public.create_quest_with_steps(jsonb, jsonb)
  from public, anon, authenticated;
grant execute on function public.create_quest_with_steps(jsonb, jsonb)
  to authenticated;
