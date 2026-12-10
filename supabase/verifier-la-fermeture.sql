-- VÉRIFICATION, sans rien modifier : simule trois visiteurs, puis provoque volontairement
-- une erreur finale qui annule tout et affiche le résultat dans le message d'erreur.
-- (Pas de BEGIN : l'éditeur exécute le script d'un seul bloc, l'erreur finale annule l'ensemble.
--  Toujours exécuter le texte ENTIER, sans en sélectionner une partie.)
-- Remplacer UID_DU_GERANT comme dans fermer-la-base.sql.

-- 1) visiteur anonyme (clé publique seule)
set local role anon;
do $$ declare n int; begin
  begin select count(*) into n from public.missions; perform set_config('essai.anon_lecture', n||' missions vues', true);
  exception when insufficient_privilege then perform set_config('essai.anon_lecture', 'refusée', true); end;
  begin delete from public.missions where id = '__aucune__'; perform set_config('essai.anon_ecriture', 'SUPPRESSION ACCEPTÉE', true);
  exception when insufficient_privilege then perform set_config('essai.anon_ecriture', 'refusée', true); end;
end $$;
reset role;

-- 2) quelqu'un connecté avec un AUTRE compte
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
do $$ declare n int; begin
  select count(*) into n from public.missions; perform set_config('essai.autre_lecture', n||' missions vues', true);
  begin insert into public.missions(id) values ('__essai__'); perform set_config('essai.autre_ecriture', 'AJOUT ACCEPTÉ', true);
  exception when insufficient_privilege then perform set_config('essai.autre_ecriture', 'refusée', true); end;
end $$;
reset role;

-- 3) le gérant
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"UID_DU_GERANT","role":"authenticated"}', true);
do $$ declare n int; begin
  select count(*) into n from public.missions; perform set_config('essai.gerant_lecture', n||' missions vues', true);
  begin insert into public.missions(id,prestataire_id,logement_id,date,heure_mission,heure_depart,date_arrivee,heure_arrivee,cout,consignes,gcal_event_id,statut)
          values ('__essai__','__p__','__l__','2099-01-01','09:00','','','','0','',null,'a_venir');
    update public.missions set statut='terminee' where id='__essai__';
    insert into public.missions(id,statut) values ('__essai__','a_venir') on conflict (id) do update set statut=excluded.statut;
    delete from public.missions where id = '__essai__';
    perform set_config('essai.gerant_ecriture', 'ajout, modification, import et suppression acceptés', true);
  exception when others then perform set_config('essai.gerant_ecriture', 'ÉCHEC : '||sqlerrm, true); end;
end $$;
reset role;

do $$ begin raise exception 'RÉSULTAT (rien n''a été modifié) → anonyme : lecture %, écriture %  |  autre compte : lecture %, écriture %  |  gérant : lecture %, écriture %',
  current_setting('essai.anon_lecture'), current_setting('essai.anon_ecriture'),
  current_setting('essai.autre_lecture'), current_setting('essai.autre_ecriture'),
  current_setting('essai.gerant_lecture'), current_setting('essai.gerant_ecriture'); end $$;
