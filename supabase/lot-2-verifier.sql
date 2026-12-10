-- VÉRIFICATION du lot 2, sans rien modifier : simule trois visiteurs, puis provoque volontairement
-- une erreur finale qui annule tout et affiche le résultat dans le message d'erreur.
-- Toujours exécuter le texte ENTIER. Remplacer UID_DU_GERANT comme dans lot-2-ajouts.sql.

-- 1) visiteur anonyme (clé publique seule) : ne lit rien, mais peut réveiller la base
set local role anon;
do $$ declare n int; begin
  begin select count(*) into n from public.gcal_a_supprimer; perform set_config('essai.anon_liste', n||' lignes vues', true);
  exception when insufficient_privilege then perform set_config('essai.anon_liste', 'refusée', true); end;
  begin select count(*) into n from public.reveil_base; perform set_config('essai.anon_table_reveil', 'LUE', true);
  exception when insufficient_privilege then perform set_config('essai.anon_table_reveil', 'refusée', true); end;
  begin perform public.reveil(); perform set_config('essai.anon_reveil', 'accepté', true);
  exception when others then perform set_config('essai.anon_reveil', 'ÉCHEC : '||sqlerrm, true); end;
end $$;
reset role;

-- 2) quelqu'un connecté avec un AUTRE compte
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
do $$ declare n int; begin
  select count(*) into n from public.gcal_a_supprimer; perform set_config('essai.autre_liste', n||' lignes vues', true);
  begin insert into public.gcal_a_supprimer(id,calendar_id,event_id) values ('__essai__','x','y'); perform set_config('essai.autre_ecriture', 'AJOUT ACCEPTÉ', true);
  exception when insufficient_privilege then perform set_config('essai.autre_ecriture', 'refusée', true); end;
end $$;
reset role;

-- 3) le gérant
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"UID_DU_GERANT","role":"authenticated"}', true);
do $$ begin
  begin
    insert into public.gcal_a_supprimer(id,calendar_id,event_id,libelle) values ('__essai__','x','y','essai');
    delete from public.gcal_a_supprimer where id = '__essai__';
    update public.missions set gcal_etat = gcal_etat, gcal_calendar_id = gcal_calendar_id where id = (select id from public.missions limit 1);
    perform set_config('essai.gerant', 'liste et nouvelles colonnes acceptées', true);
  exception when others then perform set_config('essai.gerant', 'ÉCHEC : '||sqlerrm, true); end;
end $$;
reset role;

do $$ declare
  avec_rdv int; agenda_note int; a_venir_sans_rdv int;
begin
  select count(*) into avec_rdv from public.missions where gcal_event_id is not null;
  select count(*) into agenda_note from public.missions where gcal_event_id is not null and gcal_calendar_id is not null;
  select count(*) into a_venir_sans_rdv from public.missions m join public.prestataires p on p.id = m.prestataire_id
    where m.gcal_event_id is null and coalesce(p.calendar_id, '') <> '' and m.date >= to_char(current_date, 'YYYY-MM-DD');
  raise exception 'RÉSULTAT (rien n''a été modifié) → anonyme : liste %, table de réveil %, réveil %  |  autre compte : liste %, écriture %  |  gérant : %  |  missions avec rendez-vous : %, agenda noté : %, missions à venir sans rendez-vous : %',
    current_setting('essai.anon_liste'), current_setting('essai.anon_table_reveil'), current_setting('essai.anon_reveil'),
    current_setting('essai.autre_liste'), current_setting('essai.autre_ecriture'), current_setting('essai.gerant'),
    avec_rdv, agenda_note, a_venir_sans_rdv;
end $$;
