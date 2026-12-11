-- VÉRIFICATION du lot 2 bis, sans rien modifier : simule trois visiteurs, puis provoque volontairement
-- une erreur finale qui annule tout et affiche le résultat dans le message d'erreur.
-- Toujours exécuter le texte ENTIER. Remplacer UID_DU_GERANT comme dans lot-2b-ajouts.sql.

-- 1) visiteur anonyme (clé publique seule)
set local role anon;
do $$ declare n int; begin
  begin select count(*) into n from public.missions_connues; perform set_config('essai.anon', n||' lignes vues', true);
  exception when insufficient_privilege then perform set_config('essai.anon', 'refusée', true); end;
end $$;
reset role;

-- 2) quelqu'un connecté avec un AUTRE compte
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
do $$ declare n int; begin
  select count(*) into n from public.missions_connues; perform set_config('essai.autre_liste', n||' lignes vues', true);
  begin insert into public.missions_connues(id,mission_id,prestataire_id,infos) values ('__essai__','x','y','{}'); perform set_config('essai.autre_ecriture', 'AJOUT ACCEPTÉ', true);
  exception when insufficient_privilege then perform set_config('essai.autre_ecriture', 'refusée', true); end;
end $$;
reset role;

-- 3) le gérant
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"UID_DU_GERANT","role":"authenticated"}', true);
do $$ begin
  begin
    insert into public.missions_connues(id,mission_id,prestataire_id,infos) values ('__essai__','x','y','{}');
    update public.missions_connues set envoye_le = now() where id = '__essai__';
    delete from public.missions_connues where id = '__essai__';
    perform set_config('essai.gerant', 'ajout, modification et suppression acceptés', true);
  exception when others then perform set_config('essai.gerant', 'ÉCHEC : '||sqlerrm, true); end;
end $$;
reset role;

do $$ declare
  a_venir int; connues int; ecarts int; vues int;
begin
  select count(*) into a_venir from public.missions
    where coalesce(prestataire_id, '') <> '' and date >= to_char((now() at time zone 'Europe/Paris')::date, 'YYYY-MM-DD');
  select count(*) into connues from public.missions_connues;
  -- missions à venir dont ce que sait le prestataire diffère, en quoi que ce soit, de la mission (il devrait y en avoir 0)
  select count(*) into ecarts from public.missions m
    join public.missions_connues c on c.id = m.id || '|' || m.prestataire_id
    left join public.logements l on l.id = m.logement_id
    where c.infos is distinct from jsonb_build_object(
      'prestataireId', m.prestataire_id, 'logementId', coalesce(m.logement_id, ''), 'logementNom', coalesce(l.nom, ''),
      'date', coalesce(m.date, ''), 'heureMission', coalesce(m.heure_mission, ''), 'heureDepart', coalesce(m.heure_depart, ''),
      'dateArrivee', coalesce(m.date_arrivee, ''), 'heureArrivee', coalesce(m.heure_arrivee, ''),
      'cout', coalesce(m.cout, ''), 'consignes', coalesce(m.consignes, ''));
  -- ce que le gérant, connecté, voit de la table : tout (sinon l'identifiant de la règle est faux)
  set local role authenticated;
  perform set_config('request.jwt.claims', '{"sub":"UID_DU_GERANT","role":"authenticated"}', true);
  select count(*) into vues from public.missions_connues;
  reset role;
  raise exception 'RÉSULTAT (rien n''a été modifié) → anonyme : liste %  |  autre compte : liste %, écriture %  |  gérant : %, voit % lignes sur %  |  missions à venir avec prestataire : %, déjà connues : %, écarts : %',
    current_setting('essai.anon'), current_setting('essai.autre_liste'), current_setting('essai.autre_ecriture'),
    current_setting('essai.gerant'), vues, connues, a_venir, connues, ecarts;
end $$;
