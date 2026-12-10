-- FERMETURE DE LA BASE (lot 1)
-- Remplacer UID_DU_GERANT par l'identifiant du compte du gérant (Authentication > Users).
-- Après ce script : seule une personne connectée avec CE compte peut lire ou écrire.
-- Exécuter le texte ENTIER d'un seul coup : l'éditeur l'envoie en une seule requête,
-- que Postgres traite en une seule transaction (tout ou rien). En cas d'erreur, rien n'est appliqué.

drop policy if exists "acces libre" on public.prestataires;
drop policy if exists "acces libre" on public.logements;
drop policy if exists "acces libre" on public.missions;

alter table public.prestataires enable row level security;
alter table public.logements    enable row level security;
alter table public.missions     enable row level security;

create policy "gerant seulement" on public.prestataires for all to authenticated
  using ((select auth.uid()) = 'UID_DU_GERANT'::uuid) with check ((select auth.uid()) = 'UID_DU_GERANT'::uuid);
create policy "gerant seulement" on public.logements for all to authenticated
  using ((select auth.uid()) = 'UID_DU_GERANT'::uuid) with check ((select auth.uid()) = 'UID_DU_GERANT'::uuid);
create policy "gerant seulement" on public.missions for all to authenticated
  using ((select auth.uid()) = 'UID_DU_GERANT'::uuid) with check ((select auth.uid()) = 'UID_DU_GERANT'::uuid);

-- Le rôle anonyme (clé publique seule) n'a plus aucun droit ; le rôle connecté garde le strict nécessaire.
revoke all on public.prestataires, public.logements, public.missions from anon;
revoke truncate, references, trigger on public.prestataires, public.logements, public.missions from authenticated;

-- Garde-fou : refuse de valider s'il reste une autre règle que « gerant seulement »
-- (les règles s'additionnent : une ancienne règle ouverte laisserait la base ouverte).
do $$ begin
  if exists (select 1 from pg_policies where schemaname='public' and tablename in ('prestataires','logements','missions') and policyname<>'gerant seulement') then
    raise exception 'Une autre règle d''accès existe encore : rien n''a été appliqué.';
  end if;
  if (select count(*) from pg_policies where schemaname='public' and tablename in ('prestataires','logements','missions') and policyname='gerant seulement')<>3 then
    raise exception 'Les trois règles « gerant seulement » ne sont pas en place : rien n''a été appliqué.';
  end if;
end $$;

