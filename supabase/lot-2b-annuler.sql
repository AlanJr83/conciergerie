-- RETOUR EN ARRIÈRE du lot 2 bis : retire la table des récapitulatifs.
-- À n'utiliser qu'APRÈS avoir remis en ligne la page du lot 2 (sinon la page ne se charge plus),
-- et après avoir remis dans EmailJS le texte du modèle principal du lot 2.
-- Ce qui est perdu : ce que chaque prestataire sait de ses missions, donc les récapitulatifs en attente.
-- Exécuter le texte ENTIER d'un seul coup (tout ou rien).
drop table if exists public.missions_connues;
