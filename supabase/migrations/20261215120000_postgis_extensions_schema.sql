-- PostGIS moves from public to the extensions schema.
--
-- 20260417140000 created it in public, which the Data API serves. Its spatial_ref_sys table came
-- with it, RLS off and open to anon and authenticated: anyone holding the anon key could read,
-- change or empty it (Supabase lint 0013, rls_disabled_in_public). The table belongs to
-- supabase_admin, so RLS cannot be turned on from here; the fix Supabase documents is to keep
-- extensions out of the exposed schema (lint 0014, extension_in_public), which also takes
-- PostGIS's SECURITY DEFINER st_estimatedextent off /rest/v1/rpc (lints 0028, 0029).
--
-- PostGIS cannot be relocated with ALTER EXTENSION ... SET SCHEMA since 2.3, so it is dropped and
-- created again in extensions, as Supabase's PostGIS guide describes (Troubleshooting):
-- https://supabase.com/docs/guides/database/extensions/postgis
--
-- The only thing outside the extension built on its types is places.geo_location and its index.
-- The column is parked as WKB across the swap, so every point comes back as it was, in place: no
-- row is updated and no trigger fires. DROP EXTENSION has no CASCADE on purpose: if anything else
-- still depends on PostGIS, the migration stops instead of dropping it.
--
-- PostGIS caches its type OIDs per connection, so one that used it before this commits fails after
-- with "no spatial operator found for 'st_dwithin'". Close PostgREST's connections right after
-- (it reconnects by itself):
--   select pg_terminate_backend(pid) from pg_stat_activity where usename = 'authenticator';

drop index public.places_geo_location_gist;

alter table public.places
  alter column geo_location type bytea using public.st_asbinary(geo_location);

drop extension postgis;
create extension postgis with schema extensions;

alter table public.places
  alter column geo_location type extensions.geography(Point, 4326)
  using extensions.st_geogfromwkb(geo_location);

create index places_geo_location_gist on public.places using gist (geo_location);

-- These three call PostGIS unqualified and find it through their search_path. Production already
-- pins it (20261014121626_function_grants_and_search_path); it is pinned here too, so the move does
-- not rest on a setting this repository does not carry.
alter function public.sync_places_geo_location()
  set search_path = public, extensions;
alter function public.get_nearby_saved_places(uuid, double precision, double precision, double precision, text, integer, integer)
  set search_path = public, extensions;
alter function public.count_nearby_saved_places(uuid, double precision, double precision, double precision, text)
  set search_path = public, extensions;

-- partner_browse_places names PostGIS by schema under an empty search_path: same body, now
-- pointing at extensions. CREATE OR REPLACE keeps its grants (service_role only).
create or replace function public.partner_browse_places(
  p_lng        double precision,
  p_lat        double precision,
  p_radius_m   double precision,
  p_categories text[],
  p_sort       text,
  p_limit      integer,
  p_offset     integer
)
returns table (
  id              uuid,
  name            text,
  category        text,
  types           jsonb,
  location        jsonb,
  rating          numeric,
  rating_count    integer,
  business_status text,
  saves           bigint,
  distance_m      double precision
)
language sql
stable
security invoker
set search_path = ''
as $$
  with
  origin as (
    select extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography as geog
  ),
  near as (
    select p.id, p.name, p.category, p.types, p.location, p.rating, p.rating_count, p.business_status,
           (select count(*) from public.saved_places as s where s.place_id = p.id) as saves,
           extensions.st_distance(p.geo_location, origin.geog) as distance_m
    from public.places as p, origin
    where p.geo_location is not null
      and extensions.st_dwithin(p.geo_location, origin.geog, p_radius_m)
      and (p_categories is null or p.category = any (p_categories))
  )
  select n.id, n.name, n.category, n.types, n.location, n.rating, n.rating_count, n.business_status, n.saves, n.distance_m
  from near as n
  order by
    case when p_sort = 'saves' then n.saves end desc nulls last,
    n.distance_m,
    n.id
  limit greatest(p_limit, 0)
  offset greatest(p_offset, 0);
$$;
