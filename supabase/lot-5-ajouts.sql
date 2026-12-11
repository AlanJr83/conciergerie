-- LOT 5 : Rivage Opérations. Onglets Linge et Frais, accès du partenaire blanchisserie.
-- Uniquement des AJOUTS : aucune donnée existante n'est modifiée ni effacée.
-- Aucun identifiant à recopier : celui du gérant est relu dans les règles déjà en place.
-- Exécuter le texte ENTIER d'un seul coup : l'éditeur l'envoie en une seule requête,
-- que Postgres traite en une seule transaction (tout ou rien). En cas d'erreur, rien n'est appliqué.
--
-- Ce que le partenaire peut faire, et rien d'autre :
--   - savoir qu'il est le partenaire (fonction mon_role) ;
--   - lire les lots de linge, sans prix ni logement autre que le nom (fonction linge_partenaire) ;
--   - noter « récupéré », « rapporté au local » ou « remis » sur un lot (fonction linge_noter).
-- Il n'a aucune règle d'accès sur aucune table : les tables lui renvoient zéro ligne et refusent toute écriture.
-- Couper son accès : passer « actif » à false dans la table acces (bouton dans l'onglet Linge).

-- 1. Frais : passages, achats et sous-traitances, à refacturer aux propriétaires.
create table if not exists public.frais (
  id text primary key,
  type text not null check (type in ('passage', 'achat', 'sous_traitance')),
  logement_id text,
  logement_nom text not null default '' check (char_length(logement_nom) <= 200),
  date text not null check (date ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  montant_centimes integer not null check (montant_centimes between 0 and 100000000),
  libelle text not null default '' check (char_length(libelle) <= 500),
  lieu text not null default '' check (char_length(lieu) <= 200),
  metier text not null default '' check (char_length(metier) <= 100),
  artisan text not null default '' check (char_length(artisan) <= 200),
  a_refacturer boolean not null default true,
  refacture_le text check (refacture_le is null or refacture_le ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  cree_le timestamptz not null default now()
);

-- 2. Linge : sacs déposés au local, récupérés puis rapportés par le partenaire.
create table if not exists public.linge (
  id text primary key,
  logement_id text,
  logement_nom text not null default '' check (char_length(logement_nom) <= 200),
  nb_sacs integer not null check (nb_sacs between 1 and 99),
  prix_sac_centimes integer not null default 3000 check (prix_sac_centimes between 0 and 10000000),
  date_depot text not null check (date_depot ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  date_retour_max text check (date_retour_max is null or date_retour_max ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  note text not null default '' check (char_length(note) <= 1000),
  etape text not null default 'local' check (etape in ('local', 'recupere', 'rapporte')),
  recupere_le timestamptz,
  rapporte_le timestamptz,
  rapporte_ou text check (rapporte_ou is null or rapporte_ou in ('local', 'remis')),
  remis_a text not null default '' check (char_length(remis_a) <= 100),
  cree_le timestamptz not null default now(),
  constraint linge_rapporte_coherent check ((etape = 'rapporte') = (rapporte_ou is not null))
);

-- 3. Accès des comptes autres que le gérant (aujourd'hui : le partenaire blanchisserie).
create table if not exists public.acces (
  user_id uuid primary key,
  role text not null check (role in ('blanchisserie')),
  actif boolean not null default true,
  nom text not null default '' check (char_length(nom) <= 100),
  remise_nom text not null default '' check (char_length(remise_nom) <= 100),
  cree_le timestamptz not null default now()
);

alter table public.frais enable row level security;
alter table public.linge enable row level security;
alter table public.acces enable row level security;
revoke all on public.frais, public.linge, public.acces from anon, authenticated;
grant select, insert, update, delete on public.frais, public.linge, public.acces to authenticated;

-- Règles « gerant seulement » et fonctions, avec l'identifiant du gérant relu dans la règle des missions.
do $do$
declare g uuid;
begin
  select substring(qual from '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}')::uuid into g
    from pg_policies where schemaname = 'public' and tablename = 'missions' and policyname = 'gerant seulement';
  if g is null then
    raise exception 'Identifiant du gérant introuvable dans la règle des missions : rien n''a été appliqué.';
  end if;

  execute 'drop policy if exists "gerant seulement" on public.frais';
  execute 'drop policy if exists "gerant seulement" on public.linge';
  execute 'drop policy if exists "gerant seulement" on public.acces';
  execute format('create policy "gerant seulement" on public.frais for all to authenticated using ((select auth.uid()) = %L::uuid) with check ((select auth.uid()) = %L::uuid)', g, g);
  execute format('create policy "gerant seulement" on public.linge for all to authenticated using ((select auth.uid()) = %L::uuid) with check ((select auth.uid()) = %L::uuid)', g, g);
  execute format('create policy "gerant seulement" on public.acces for all to authenticated using ((select auth.uid()) = %L::uuid) with check ((select auth.uid()) = %L::uuid)', g, g);

  -- Qui est connecté : le gérant, le partenaire (actif ou coupé, avec le nom de la personne à qui il peut remettre le linge), ou personne de connu.
  execute format($f$
    create or replace function public.mon_role()
    returns jsonb
    language sql stable security definer
    set search_path = ''
    as $body$
      select case
        when (select auth.uid()) = %L::uuid then jsonb_build_object('role', 'gerant')
        else coalesce(
          (select jsonb_build_object('role', a.role, 'actif', a.actif, 'remise', a.remise_nom)
             from public.acces a where a.user_id = (select auth.uid())),
          jsonb_build_object('role', 'aucun'))
      end
    $body$
  $f$, g);
end
$do$;

-- Lots de linge vus par le partenaire : en cours, rapportés depuis moins de 31 jours, ou déposés ce mois-ci.
-- Ni prix, ni identifiant de logement : seulement le nom du logement recopié sur le lot.
create or replace function public.linge_partenaire()
returns table (id text, logement_nom text, nb_sacs integer, date_depot text, date_retour_max text, note text,
               etape text, recupere_le timestamptz, rapporte_le timestamptz, rapporte_ou text, remis_a text)
language plpgsql stable security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if not exists (select 1 from public.acces a
                  where a.user_id = (select auth.uid()) and a.role = 'blanchisserie' and a.actif) then
    raise exception 'accès refusé' using errcode = '42501';
  end if;
  return query
    select l.id, l.logement_nom, l.nb_sacs, l.date_depot, l.date_retour_max, l.note,
           l.etape, l.recupere_le, l.rapporte_le, l.rapporte_ou, l.remis_a
      from public.linge l
     where l.etape <> 'rapporte'
        or l.rapporte_le > now() - interval '31 days'
        or l.date_depot >= to_char(date_trunc('month', now() at time zone 'Europe/Paris'), 'YYYY-MM-DD')
     order by l.date_depot, l.id;
end
$$;

-- Le partenaire note l'étape d'un lot. Il peut revenir en arrière (erreur de doigt),
-- mais ne touche plus à un lot rapporté depuis plus de 2 jours.
create or replace function public.linge_noter(p_id text, p_etape text, p_ou text default null)
returns void
language plpgsql volatile security definer
set search_path = ''
as $$
#variable_conflict use_column
declare v_remise text;
begin
  select a.remise_nom into v_remise from public.acces a
   where a.user_id = (select auth.uid()) and a.role = 'blanchisserie' and a.actif;
  if not found then
    raise exception 'accès refusé' using errcode = '42501';
  end if;
  if p_etape is null or p_etape not in ('local', 'recupere', 'rapporte') then
    raise exception 'étape inconnue' using errcode = '22023';
  end if;
  if p_etape = 'rapporte' and (p_ou is null or p_ou not in ('local', 'remis')) then
    raise exception 'lieu de retour inconnu' using errcode = '22023';
  end if;
  update public.linge l set
    etape = p_etape,
    recupere_le = case when p_etape = 'local' then null else coalesce(l.recupere_le, now()) end,
    rapporte_le = case when p_etape = 'rapporte' then coalesce(l.rapporte_le, now()) else null end,
    rapporte_ou = case when p_etape = 'rapporte' then p_ou else null end,
    remis_a = case when p_etape = 'rapporte' and p_ou = 'remis' then coalesce(v_remise, '') else '' end
   where l.id = p_id
     and (l.etape <> 'rapporte' or l.rapporte_le > now() - interval '2 days');
  if not found then
    raise exception 'lot introuvable ou trop ancien' using errcode = 'P0002';
  end if;
end
$$;

-- Personne d'anonyme ne peut appeler ces fonctions ; un compte connecté le peut (elles vérifient qui il est).
revoke all on function public.mon_role() from public, anon;
revoke all on function public.linge_partenaire() from public, anon;
revoke all on function public.linge_noter(text, text, text) from public, anon;
grant execute on function public.mon_role() to authenticated;
grant execute on function public.linge_partenaire() to authenticated;
grant execute on function public.linge_noter(text, text, text) to authenticated;

-- Garde-fou : refuse de valider si la base n'est pas restée fermée.
do $$
declare
  tables text[] := array['prestataires', 'logements', 'missions', 'gcal_a_supprimer', 'missions_connues', 'frais', 'linge', 'acces'];
  g text;
begin
  if exists (select 1 from information_schema.role_table_grants where table_schema = 'public' and grantee = 'anon') then
    raise exception 'Le rôle anonyme a un droit sur une table : rien n''a été appliqué.';
  end if;
  if exists (select 1 from pg_policies where schemaname = 'public' and policyname <> 'gerant seulement') then
    raise exception 'Une autre règle d''accès que « gerant seulement » existe : rien n''a été appliqué.';
  end if;
  if (select count(*) from pg_policies where schemaname = 'public' and policyname = 'gerant seulement'
        and tablename = any (tables)) <> 8 then
    raise exception 'Les huit règles « gerant seulement » ne sont pas en place : rien n''a été appliqué.';
  end if;
  if (select count(distinct qual) <> 1 or count(distinct with_check) <> 1 or bool_or(qual is distinct from with_check)
             or bool_or(cmd <> 'ALL') or bool_or(roles <> '{authenticated}'::name[])
        from pg_policies where schemaname = 'public' and policyname = 'gerant seulement') then
    raise exception 'Les règles « gerant seulement » ne désignent pas toutes le même compte : rien n''a été appliqué.';
  end if;
  if (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
        where n.nspname = 'public' and c.relrowsecurity and c.relname = any (tables)) <> 8 then
    raise exception 'La protection par règles n''est pas active sur les huit tables : rien n''a été appliqué.';
  end if;
  if has_function_privilege('anon', 'public.mon_role()', 'EXECUTE')
     or has_function_privilege('anon', 'public.linge_partenaire()', 'EXECUTE')
     or has_function_privilege('anon', 'public.linge_noter(text, text, text)', 'EXECUTE') then
    raise exception 'Le rôle anonyme peut appeler une fonction : rien n''a été appliqué.';
  end if;
  if exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
              where n.nspname = 'public' and p.prosecdef
                and (p.proconfig is null or not exists (select 1 from unnest(p.proconfig) c where c like 'search_path=%'))) then
    raise exception 'Une fonction à droits élevés n''a pas de chemin de recherche fixé : rien n''a été appliqué.';
  end if;
  select substring(qual from '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}') into g
    from pg_policies where schemaname = 'public' and tablename = 'missions' and policyname = 'gerant seulement';
  if position(g in pg_get_functiondef('public.mon_role()'::regprocedure)) = 0 then
    raise exception 'La fonction mon_role ne désigne pas le gérant des règles : rien n''a été appliqué.';
  end if;
end $$;
