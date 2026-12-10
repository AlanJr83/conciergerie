-- RETOUR EN ARRIÈRE : remet exactement l'état relevé avant le lot 1 (voir etat-avant-lot-1.md).
-- À n'utiliser qu'en cas de problème : la base redevient ouverte à tous.
-- Exécuter le texte ENTIER d'un seul coup : l'éditeur l'envoie en une seule requête,
-- que Postgres traite en une seule transaction (tout ou rien). En cas d'erreur, rien n'est appliqué.

drop policy if exists "gerant seulement" on public.prestataires;
drop policy if exists "gerant seulement" on public.logements;
drop policy if exists "gerant seulement" on public.missions;

create policy "acces libre" on public.prestataires as permissive for all to public using (true);
create policy "acces libre" on public.logements    as permissive for all to public using (true);
create policy "acces libre" on public.missions     as permissive for all to public using (true);

grant all on public.prestataires, public.logements, public.missions to anon, authenticated;

