# État de la base Supabase avant le lot 1 (relevé le 10/12/2026)

Relevé en lecture seule dans l'éditeur SQL du tableau de bord (aucune donnée affichée).

- Tables : `prestataires` (6 lignes), `logements` (34), `missions` (45). Toutes les colonnes en `text`, plus `created_at timestamp default now()` ; `missions.statut text default 'a_venir'`.
- Contraintes : clés primaires sur `id` uniquement. Pas de clé étrangère, pas de déclencheur, pas de fonction, pas de vue, pas de stockage de fichiers.
- RLS activé sur les trois tables, avec une seule politique par table : `"acces libre"`, PERMISSIVE, FOR ALL, TO public, USING (true), sans WITH CHECK.
- Droits : `anon` et `authenticated` ont tous les droits (DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE) sur les trois tables.
- Comptes Supabase Auth : 0.

Conséquence : toute personne possédant la clé publique (écrite dans la page et dans l'historique public du dépôt) peut lire, modifier ou effacer toutes les données.
