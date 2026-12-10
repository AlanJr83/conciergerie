-- FERMETURE DE LA BASE (lot 1)
-- Remplacer UID_DU_GERANT par l'identifiant du compte du gérant (Authentication > Users).
-- Après ce script : seule une personne connectée avec CE compte peut lire ou écrire.
begin;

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

commit;
