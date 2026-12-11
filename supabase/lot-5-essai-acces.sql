-- ESSAI DES DROITS DU LOT 5, POUR LA BASE D'ESSAI UNIQUEMENT.
-- Simule quatre visiteurs : le partenaire blanchisserie, un compte inconnu, le gérant, et l'anonyme.
-- Se termine TOUJOURS par une erreur volontaire, qui annule tout : rien ne reste dans la base.
-- Le message de cette erreur est le résultat : « ESSAI RÉUSSI : n sur n » ou « ESSAI ÉCHOUÉ » et la liste des écarts.

do $$
declare
  g uuid;
  p uuid := '11111111-2222-4333-8444-555555555555';
  q uuid := '99999999-8888-4777-8666-555555555555';
  rapport text := '';
  n int := 0;
  ok int := 0;
  v bigint;
  j jsonb;
  t text;
  auj text := to_char(now() at time zone 'Europe/Paris', 'YYYY-MM-DD');
begin
  select substring(qual from '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}')::uuid into g
    from pg_policies where schemaname = 'public' and tablename = 'missions' and policyname = 'gerant seulement';

  -- Préparation, avec les droits de l'éditeur.
  insert into public.acces (user_id, role, nom, remise_nom) values (p, 'blanchisserie', 'Essai', 'Prénom-essai');
  insert into public.linge (id, logement_nom, nb_sacs, date_depot, etape, recupere_le, rapporte_le, rapporte_ou) values
    ('essai-l1', 'Villa Essai', 3, auj, 'local', null, null, null),
    ('essai-l2', 'Villa Essai 2', 1, auj, 'recupere', now(), null, null),
    ('essai-l3', 'Vieux lot', 2, '2020-01-15', 'rapporte', now() - interval '41 days', now() - interval '40 days', 'local');
  insert into public.frais (id, type, logement_nom, date, montant_centimes) values ('essai-f1', 'achat', 'Villa Essai', auj, 1890);

  -- 1. Le partenaire.
  perform set_config('request.jwt.claims', json_build_object('sub', p, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
  foreach t in array array['prestataires', 'logements', 'missions', 'gcal_a_supprimer', 'missions_connues', 'frais', 'linge', 'acces'] loop
    n := n + 1;
    execute format('select count(*) from public.%I', t) into v;
    if v = 0 then ok := ok + 1; else rapport := rapport || ' | partenaire lit ' || t || ' (' || v || ' lignes)'; end if;
  end loop;
  n := n + 1;
  begin
    insert into public.frais (id, type, date, montant_centimes) values ('essai-x', 'achat', auj, 1);
    rapport := rapport || ' | partenaire ajoute un frais';
  exception when others then
    if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | ajout frais : ' || sqlstate; end if;
  end;
  n := n + 1;
  begin
    insert into public.acces (user_id, role) values (q, 'blanchisserie');
    rapport := rapport || ' | partenaire ajoute un accès';
  exception when others then
    if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | ajout accès : ' || sqlstate; end if;
  end;
  n := n + 1;
  update public.linge set nb_sacs = 9, prix_sac_centimes = 1 where id = 'essai-l1';
  get diagnostics v = row_count;
  if v = 0 then ok := ok + 1; else rapport := rapport || ' | partenaire modifie un lot directement'; end if;
  n := n + 1;
  update public.acces set actif = true, remise_nom = 'pirate';
  get diagnostics v = row_count;
  if v = 0 then ok := ok + 1; else rapport := rapport || ' | partenaire modifie son accès'; end if;
  n := n + 1;
  delete from public.linge where id like 'essai-%';
  get diagnostics v = row_count;
  if v = 0 then ok := ok + 1; else rapport := rapport || ' | partenaire efface des lots'; end if;
  n := n + 1;
  j := public.mon_role();
  if j ->> 'role' = 'blanchisserie' and (j ->> 'actif')::boolean and j ->> 'remise' = 'Prénom-essai' then ok := ok + 1;
  else rapport := rapport || ' | mon_role partenaire : ' || j::text; end if;
  n := n + 1;
  select string_agg(x.id, ',' order by x.id) into t from public.linge_partenaire() x where x.id like 'essai-%';
  if t = 'essai-l1,essai-l2' then ok := ok + 1; else rapport := rapport || ' | lots vus : ' || coalesce(t, 'aucun'); end if;
  n := n + 1;
  if pg_get_function_result('public.linge_partenaire()'::regprocedure) not like '%prix%'
     and pg_get_function_result('public.linge_partenaire()'::regprocedure) not like '%logement_id%' then ok := ok + 1;
  else rapport := rapport || ' | linge_partenaire montre le prix ou le logement'; end if;
  n := n + 1;
  perform public.linge_noter('essai-l1', 'recupere');
  select x.etape into t from public.linge_partenaire() x where x.id = 'essai-l1';
  if t = 'recupere' then ok := ok + 1; else rapport := rapport || ' | noter récupéré : ' || coalesce(t, 'rien'); end if;
  n := n + 1;
  perform public.linge_noter('essai-l2', 'rapporte', 'remis');
  select x.etape || '/' || x.rapporte_ou || '/' || x.remis_a into t from public.linge_partenaire() x where x.id = 'essai-l2';
  if t = 'rapporte/remis/Prénom-essai' then ok := ok + 1; else rapport := rapport || ' | noter remis : ' || coalesce(t, 'rien'); end if;
  n := n + 1;
  perform public.linge_noter('essai-l2', 'recupere');
  select x.etape || '/' || coalesce(x.rapporte_ou, '-') || '/' || x.remis_a || '/' || (x.recupere_le is not null)::text into t
    from public.linge_partenaire() x where x.id = 'essai-l2';
  if t = 'recupere/-//true' then ok := ok + 1; else rapport := rapport || ' | annuler rapporté : ' || coalesce(t, 'rien'); end if;
  n := n + 1;
  begin
    perform public.linge_noter('essai-l3', 'local');
    rapport := rapport || ' | partenaire modifie un vieux lot';
  exception when others then
    if sqlstate = 'P0002' then ok := ok + 1; else rapport := rapport || ' | vieux lot : ' || sqlstate; end if;
  end;
  n := n + 1;
  begin
    perform public.linge_noter('essai-l1', 'nimporte');
    rapport := rapport || ' | étape inconnue acceptée';
  exception when others then
    if sqlstate = '22023' then ok := ok + 1; else rapport := rapport || ' | étape inconnue : ' || sqlstate; end if;
  end;
  n := n + 1;
  begin
    perform public.linge_noter('essai-l1', 'rapporte', null);
    rapport := rapport || ' | rapporté sans lieu accepté';
  exception when others then
    if sqlstate = '22023' then ok := ok + 1; else rapport := rapport || ' | rapporté sans lieu : ' || sqlstate; end if;
  end;
  n := n + 1;
  begin
    perform public.linge_noter('essai-inexistant', 'recupere');
    rapport := rapport || ' | lot inexistant accepté';
  exception when others then
    if sqlstate = 'P0002' then ok := ok + 1; else rapport := rapport || ' | lot inexistant : ' || sqlstate; end if;
  end;

  -- 2. Le partenaire dont l'accès est coupé.
  execute 'reset role';
  update public.acces set actif = false where user_id = p;
  execute 'set local role authenticated';
  n := n + 1;
  j := public.mon_role();
  if j ->> 'role' = 'blanchisserie' and not (j ->> 'actif')::boolean then ok := ok + 1;
  else rapport := rapport || ' | mon_role coupé : ' || j::text; end if;
  n := n + 1;
  begin
    perform * from public.linge_partenaire();
    rapport := rapport || ' | accès coupé : lecture possible';
  exception when others then
    if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | accès coupé lecture : ' || sqlstate; end if;
  end;
  n := n + 1;
  begin
    perform public.linge_noter('essai-l1', 'local');
    rapport := rapport || ' | accès coupé : écriture possible';
  exception when others then
    if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | accès coupé écriture : ' || sqlstate; end if;
  end;

  -- 3. Un compte connecté inconnu.
  perform set_config('request.jwt.claims', json_build_object('sub', q, 'role', 'authenticated')::text, true);
  n := n + 1;
  j := public.mon_role();
  if j ->> 'role' = 'aucun' then ok := ok + 1; else rapport := rapport || ' | mon_role inconnu : ' || j::text; end if;
  n := n + 1;
  begin
    perform * from public.linge_partenaire();
    rapport := rapport || ' | inconnu : lecture du linge possible';
  exception when others then
    if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | inconnu lecture : ' || sqlstate; end if;
  end;
  n := n + 1;
  select count(*) into v from public.linge;
  if v = 0 then ok := ok + 1; else rapport := rapport || ' | inconnu lit la table linge'; end if;

  -- 4. Le gérant.
  perform set_config('request.jwt.claims', json_build_object('sub', g, 'role', 'authenticated')::text, true);
  n := n + 1;
  j := public.mon_role();
  if j ->> 'role' = 'gerant' then ok := ok + 1; else rapport := rapport || ' | mon_role gérant : ' || j::text; end if;
  n := n + 1;
  select count(*) into v from public.linge where id like 'essai-%';
  if v = 3 then ok := ok + 1; else rapport := rapport || ' | gérant voit ' || v || ' lots'; end if;
  n := n + 1;
  select count(*) into v from public.frais where id like 'essai-%';
  if v = 1 then ok := ok + 1; else rapport := rapport || ' | gérant voit ' || v || ' frais'; end if;
  n := n + 1;
  select count(*) into v from public.acces where user_id = p;
  if v = 1 then ok := ok + 1; else rapport := rapport || ' | gérant ne voit pas l''accès'; end if;
  n := n + 1;
  update public.acces set actif = true where user_id = p;
  get diagnostics v = row_count;
  if v = 1 then ok := ok + 1; else rapport := rapport || ' | gérant ne peut pas rétablir l''accès'; end if;
  n := n + 1;
  begin
    perform * from public.linge_partenaire();
    rapport := rapport || ' | le gérant passe par la fonction du partenaire';
  exception when others then
    if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | gérant fonction : ' || sqlstate; end if;
  end;

  -- 5. L'anonyme (la clé publique seule).
  execute 'reset role';
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  execute 'set local role anon';
  n := n + 1;
  begin
    j := public.mon_role();
    rapport := rapport || ' | anonyme appelle mon_role';
  exception when others then
    if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | anonyme mon_role : ' || sqlstate; end if;
  end;
  n := n + 1;
  begin
    perform public.linge_noter('essai-l1', 'local');
    rapport := rapport || ' | anonyme appelle linge_noter';
  exception when others then
    if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | anonyme linge_noter : ' || sqlstate; end if;
  end;
  foreach t in array array['frais', 'linge', 'acces'] loop
    n := n + 1;
    begin
      execute format('select count(*) from public.%I', t) into v;
      rapport := rapport || ' | anonyme lit ' || t;
    exception when others then
      if sqlstate = '42501' then ok := ok + 1; else rapport := rapport || ' | anonyme ' || t || ' : ' || sqlstate; end if;
    end;
  end loop;

  execute 'reset role';
  raise exception 'ESSAI % : % sur % vérifications réussies%',
    case when ok = n then 'RÉUSSI' else 'ÉCHOUÉ' end, ok, n, rapport;
end $$;
