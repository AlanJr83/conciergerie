-- VÉRIFICATION DU LOT 5 (lecture seule) : chaque ligne doit dire « oui ».

with t(nom) as (values ('prestataires'), ('logements'), ('missions'), ('gcal_a_supprimer'), ('missions_connues'), ('frais'), ('linge'), ('acces'))
select 'Les huit tables existent' as verification,
       case when (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
                   where n.nspname = 'public' and c.relname in (select nom from t)) = 8 then 'oui' else 'NON' end as resultat
union all
select 'Protection par règles active sur les huit',
       case when (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
                   where n.nspname = 'public' and c.relrowsecurity and c.relname in (select nom from t)) = 8 then 'oui' else 'NON' end
union all
select 'Huit règles « gerant seulement », identiques',
       case when (select count(*) = 8 and count(distinct qual) = 1 and bool_and(qual is not distinct from with_check) and bool_and(cmd = 'ALL')
                    from pg_policies where schemaname = 'public' and policyname = 'gerant seulement') then 'oui' else 'NON' end
union all
select 'Aucune autre règle d''accès',
       case when not exists (select 1 from pg_policies where schemaname = 'public' and policyname <> 'gerant seulement') then 'oui' else 'NON' end
union all
select 'Aucun droit du rôle anonyme sur une table',
       case when not exists (select 1 from information_schema.role_table_grants where table_schema = 'public' and grantee = 'anon')
             and not exists (select 1 from t where has_table_privilege('anon', 'public.' || t.nom, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER'))
            then 'oui' else 'NON' end
union all
select 'Aucune fonction appelable sans connexion',
       case when not (has_function_privilege('anon', 'public.mon_role()', 'EXECUTE')
                   or has_function_privilege('anon', 'public.linge_partenaire()', 'EXECUTE')
                   or has_function_privilege('anon', 'public.linge_noter(text, text, text)', 'EXECUTE')) then 'oui' else 'NON' end
union all
select 'mon_role désigne le gérant des règles',
       case when position((select substring(qual from '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}')
                             from pg_policies where schemaname = 'public' and tablename = 'missions' and policyname = 'gerant seulement')
                          in pg_get_functiondef('public.mon_role()'::regprocedure)) > 0 then 'oui' else 'NON' end
union all
select 'Comptes partenaires actifs : ' || (select count(*) from public.acces where actif)::text, 'info'
union all
select 'Frais : ' || (select count(*) from public.frais)::text || ' · lots de linge : ' || (select count(*) from public.linge)::text, 'info';
