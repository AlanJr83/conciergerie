-- RETOUR EN ARRIÈRE DU LOT 5 : retire les tables frais, linge et acces, et les trois fonctions.
-- ATTENTION : efface les frais et le linge saisis depuis le lot 5. Faire d'abord un export
-- (bouton « Exporter une sauvegarde » de l'appli) si des données y ont été entrées.
-- Ne touche ni aux prestataires, ni aux logements, ni aux missions.
-- Remettre AVANT la page d'avant le lot 5 (conciergerie.html de 32faf1f) : l'ancienne page n'utilise pas ces tables.
-- Exécuter le texte ENTIER d'un seul coup (une seule transaction, tout ou rien).
-- Ensuite, supprimer le compte du partenaire (Authentication, Users) : il ne donne plus accès à rien,
-- mais il pourrait encore se connecter à l'ancienne page, vide pour lui.

drop function if exists public.linge_noter(text, text, text);
drop function if exists public.linge_partenaire();
drop function if exists public.mon_role();
drop table if exists public.acces;
drop table if exists public.linge;
drop table if exists public.frais;

do $$ begin
  if exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
              where n.nspname = 'public' and c.relname in ('frais', 'linge', 'acces')) then
    raise exception 'Une table du lot 5 est encore là : rien n''a été appliqué.';
  end if;
  if (select count(*) from pg_policies where schemaname = 'public' and policyname = 'gerant seulement'
        and tablename in ('prestataires', 'logements', 'missions', 'gcal_a_supprimer', 'missions_connues')) <> 5 then
    raise exception 'Les cinq règles « gerant seulement » d''avant le lot 5 ne sont plus en place : rien n''a été appliqué.';
  end if;
end $$;
