-- RETOUR EN ARRIÈRE du lot 2 : retire les ajouts de lot-2-ajouts.sql.
-- Rarement utile : l'ancienne page fonctionne avec ces ajouts. À n'utiliser que pour revenir
-- exactement à l'état d'avant, APRÈS avoir remis l'ancienne page en ligne.
-- Ce qui est perdu : la liste des rendez-vous « à retirer » et l'état « à jour » de chaque agenda.
-- AVANT : désactiver la tâche GitHub « Réveil de la base Supabase » (onglet Actions du dépôt → cette tâche
-- → « ⋯ » → Disable workflow), ou retirer le fichier .github/workflows/reveil-supabase.yml.
-- Sinon elle échoue tous les 3 jours, et la base, qui n'est plus réveillée, peut être mise en pause
-- par Supabase après 7 jours sans activité.
-- Exécuter le texte ENTIER d'un seul coup (tout ou rien).
drop function if exists public.reveil();
drop table if exists public.reveil_base;
drop table if exists public.gcal_a_supprimer;
alter table public.missions drop column if exists gcal_etat;
alter table public.missions drop column if exists gcal_calendar_id;
