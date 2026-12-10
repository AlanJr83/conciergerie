-- LOT 2 : ajouts pour l'agenda Google et pour le réveil de la base.
-- Uniquement des AJOUTS : aucune donnée existante n'est effacée. Seule la nouvelle colonne
-- gcal_calendar_id est remplie, pour noter dans quel agenda se trouve chaque rendez-vous existant.
-- L'ancienne page fonctionne avec ces ajouts, mais publier la nouvelle page JUSTE APRÈS, sans modifier
-- de mission entre les deux : l'ancienne page ne note pas dans quel agenda elle crée un rendez-vous.
-- Remplacer UID_DU_GERANT par l'identifiant du compte du gérant (le même que dans fermer-la-base.sql).
-- Exécuter le texte ENTIER d'un seul coup : l'éditeur l'envoie en une seule requête,
-- que Postgres traite en une seule transaction (tout ou rien).

-- 1) Missions : dans quel agenda est le rendez-vous, et s'il est à jour (« ok » ou « a_faire »).
alter table public.missions add column if not exists gcal_calendar_id text;
alter table public.missions add column if not exists gcal_etat text;
update public.missions m set gcal_calendar_id = p.calendar_id
  from public.prestataires p
  where m.prestataire_id = p.id and m.gcal_event_id is not null and m.gcal_calendar_id is null
    and coalesce(p.calendar_id, '') <> '';

-- 2) Rendez-vous à retirer d'un agenda, quand Google n'a pas pu le faire tout de suite.
create table if not exists public.gcal_a_supprimer (
  id text primary key,
  calendar_id text not null,
  event_id text not null,
  libelle text,
  created_at timestamptz not null default now()
);
alter table public.gcal_a_supprimer enable row level security;
drop policy if exists "gerant seulement" on public.gcal_a_supprimer;
create policy "gerant seulement" on public.gcal_a_supprimer for all to authenticated
  using ((select auth.uid()) = 'UID_DU_GERANT'::uuid) with check ((select auth.uid()) = 'UID_DU_GERANT'::uuid);
revoke all on public.gcal_a_supprimer from anon, authenticated;
grant select, insert, update, delete on public.gcal_a_supprimer to authenticated;

-- 3) Réveil : la tâche GitHub appelle reveil() tous les 3 jours. C'est une petite écriture sans
--    importance (la date du dernier réveil), car Supabase ne compte que l'activité réelle de la base.
--    La table n'a aucune règle d'accès : personne ne peut la lire ni l'écrire directement.
create table if not exists public.reveil_base (
  id int primary key check (id = 1),
  derniere timestamptz not null default now()
);
insert into public.reveil_base (id) values (1) on conflict (id) do nothing;
alter table public.reveil_base enable row level security;
revoke all on public.reveil_base from anon, authenticated;
create or replace function public.reveil() returns timestamptz
  language sql security definer set search_path = ''
  as $$ update public.reveil_base set derniere = now() where id = 1 returning derniere $$;
revoke all on function public.reveil() from public, anon, authenticated;
grant execute on function public.reveil() to anon, authenticated;

-- Garde-fou : refuse de valider si la base n'est pas restée fermée.
do $$ begin
  if exists (select 1 from information_schema.role_table_grants where table_schema = 'public' and grantee = 'anon') then
    raise exception 'Le rôle anonyme a un droit sur une table : rien n''a été appliqué.';
  end if;
  if exists (select 1 from pg_policies where schemaname = 'public' and policyname <> 'gerant seulement') then
    raise exception 'Une autre règle d''accès existe : rien n''a été appliqué.';
  end if;
  if (select count(*) from pg_policies where schemaname = 'public' and policyname = 'gerant seulement'
        and tablename in ('prestataires', 'logements', 'missions', 'gcal_a_supprimer')) <> 4 then
    raise exception 'Les quatre règles « gerant seulement » ne sont pas en place : rien n''a été appliqué.';
  end if;
end $$;
