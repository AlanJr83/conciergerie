-- LOT 2 bis : récapitulatifs d'e-mails envoyés d'un clic.
-- Uniquement des AJOUTS : aucune donnée existante n'est modifiée ni effacée.
-- La nouvelle table retient, pour chaque mission, ce que son prestataire en sait : ce que disait
-- le dernier e-mail qu'il a reçu. La page compare avec la mission actuelle pour savoir quoi lui envoyer.
-- Point de départ : on considère que chaque prestataire connaît déjà ses missions à venir telles
-- qu'elles sont aujourd'hui (il a été prévenu jusqu'ici, mission par mission). Rien ne part donc pour elles.
-- Publier la nouvelle page JUSTE APRÈS, sans modifier de mission entre les deux : une mission créée
-- par l'ancienne page entre-temps serait annoncée une seconde fois dans le premier récapitulatif.
-- Remplacer UID_DU_GERANT par l'identifiant du compte du gérant (le même que dans fermer-la-base.sql).
-- Exécuter le texte ENTIER d'un seul coup : l'éditeur l'envoie en une seule requête,
-- que Postgres traite en une seule transaction (tout ou rien).

create table if not exists public.missions_connues (
  id text primary key,                 -- identifiant de la mission, « | », identifiant du prestataire
  mission_id text not null,
  prestataire_id text not null,
  infos jsonb not null,                -- la mission telle que le prestataire la connaît
  envoye_le timestamptz not null default now()
);
alter table public.missions_connues enable row level security;
drop policy if exists "gerant seulement" on public.missions_connues;
create policy "gerant seulement" on public.missions_connues for all to authenticated
  using ((select auth.uid()) = 'UID_DU_GERANT'::uuid) with check ((select auth.uid()) = 'UID_DU_GERANT'::uuid);
revoke all on public.missions_connues from anon, authenticated;
grant select, insert, update, delete on public.missions_connues to authenticated;

-- Missions d'aujourd'hui et à venir (heure de la France), avec un prestataire : déjà connues de lui.
-- Les champs sont écrits exactement comme la page les lit (texte vide plutôt que rien).
-- Seulement si la table est vide : relancé plus tard, ce script ne doit pas faire passer pour
-- « déjà annoncées » des missions qui attendent le prochain récapitulatif.
insert into public.missions_connues (id, mission_id, prestataire_id, infos)
select m.id || '|' || m.prestataire_id, m.id, m.prestataire_id,
  jsonb_build_object(
    'prestataireId', m.prestataire_id,
    'logementId', coalesce(m.logement_id, ''),
    'logementNom', coalesce(l.nom, ''),
    'date', coalesce(m.date, ''),
    'heureMission', coalesce(m.heure_mission, ''),
    'heureDepart', coalesce(m.heure_depart, ''),
    'dateArrivee', coalesce(m.date_arrivee, ''),
    'heureArrivee', coalesce(m.heure_arrivee, ''),
    'cout', coalesce(m.cout, ''),
    'consignes', coalesce(m.consignes, ''))
from public.missions m
left join public.logements l on l.id = m.logement_id
where coalesce(m.prestataire_id, '') <> ''
  and m.date >= to_char((now() at time zone 'Europe/Paris')::date, 'YYYY-MM-DD')
  and not exists (select 1 from public.missions_connues)
on conflict (id) do nothing;

-- Garde-fou : refuse de valider si la base n'est pas restée fermée, ou si la nouvelle règle
-- ne désigne pas exactement le même compte que les règles déjà en place (identifiant mal recopié).
do $$ begin
  if exists (select 1 from information_schema.role_table_grants where table_schema = 'public' and grantee = 'anon')
     or has_table_privilege('anon', 'public.missions_connues', 'SELECT, INSERT, UPDATE, DELETE') then
    raise exception 'Le rôle anonyme a un droit sur une table : rien n''a été appliqué.';
  end if;
  if exists (select 1 from pg_policies where schemaname = 'public' and policyname <> 'gerant seulement') then
    raise exception 'Une autre règle d''accès existe : rien n''a été appliqué.';
  end if;
  if (select count(*) from pg_policies where schemaname = 'public' and policyname = 'gerant seulement'
        and tablename in ('prestataires', 'logements', 'missions', 'gcal_a_supprimer', 'missions_connues')) <> 5 then
    raise exception 'Les cinq règles « gerant seulement » ne sont pas en place : rien n''a été appliqué.';
  end if;
  if (select count(distinct qual) <> 1 or count(distinct with_check) <> 1 or bool_or(qual is distinct from with_check)
             or bool_or(cmd <> 'ALL') or bool_or(roles <> '{authenticated}'::name[])
        from pg_policies where schemaname = 'public' and policyname = 'gerant seulement') then
    raise exception 'Les règles « gerant seulement » ne désignent pas toutes le même compte : identifiant du gérant à vérifier. Rien n''a été appliqué.';
  end if;
  if (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
        where n.nspname = 'public' and c.relrowsecurity
          and c.relname in ('prestataires', 'logements', 'missions', 'gcal_a_supprimer', 'missions_connues')) <> 5 then
    raise exception 'La protection par règles n''est pas active sur les cinq tables : rien n''a été appliqué.';
  end if;
end $$;
