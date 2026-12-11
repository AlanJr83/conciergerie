-- RETOUR EN ARRIÈRE du lot 2 bis : retire la table des récapitulatifs.
-- À n'utiliser qu'APRÈS avoir remis en ligne la page du lot 2, et après avoir remis dans EmailJS
-- le texte du modèle « Mission annulée » (template_k50njii) du lot 2 : le lot 2 bis l'a repris pour
-- les récapitulatifs. Le modèle principal du lot 2 (template_k8lprcs) n'a pas été touché.
-- (Sans la table, la page du lot 2 bis reste utilisable, mais n'envoie plus aucun récapitulatif.)
-- Ce qui est perdu : ce que chaque prestataire sait de ses missions, donc les récapitulatifs en attente.
-- Exécuter le texte ENTIER d'un seul coup (tout ou rien).
drop table if exists public.missions_connues;
