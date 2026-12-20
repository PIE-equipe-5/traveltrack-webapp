-- Migration 006 — à exécuter dans le SQL editor de Supabase, APRÈS 005.
--
-- Historique des quêtes réussies du joueur connecté, pour le profil, la carte
-- et la liste des quêtes :
--   get_my_finished_quests()  quêtes dont la position a été validée
--                             ('location_verified') ou terminées ('completed'),
--                             de la plus récente à la plus ancienne
--
-- Tant que la validation par photo n'existe pas, une position validée compte
-- comme une quête réussie.
--
-- Comme pour 005 : quest_completions n'a aucune policy RLS, cette fonction
-- (security definer) ne renvoie que les lignes du joueur connecté
-- (auth.uid()) et lit quests sans appliquer sa RLS.
--
-- Le script est rejouable et s'exécute dans une seule transaction.
begin;

create or replace function public.get_my_finished_quests()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := auth.uid();
begin
  if current_user_id is null then
    raise exception 'session_expired' using errcode = 'P1007';
  end if;

  return coalesce((
    select jsonb_agg(
      jsonb_build_object(
        'quest_id', quest.id,
        'title', quest.title,
        'category', quest.category,
        'xp', quest.xp,
        'image_url', quest.image_url,
        'status', completion.status,
        'finished_at', completion.updated_at
      ) order by completion.updated_at desc
    )
    from public.quest_completions completion
    join public.quests quest on quest.id = completion.quest_id
    where completion.user_id = current_user_id
      and completion.status in ('location_verified', 'completed')
  ), '[]'::jsonb);
end;
$$;

revoke all on function public.get_my_finished_quests() from public, anon, authenticated;
grant execute on function public.get_my_finished_quests() to authenticated;

commit;
