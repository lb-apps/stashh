-- What Stashh gives a partner site (MYD Guides) through `/partner/v1`: raw place data. Two parts.
--
--   place_refresh_usage, tier 'photos'  photo calls per UTC day, held to PLACE_PHOTO_FILL_DAILY_BUDGET.
--                                       A partner's pages are built, not scrolled, so no view keeps their
--                                       photos; the API fills them for the places a partner asks for.
--   reserve_place_photo_calls           reserves photo calls from today's budget.
--   partner_browse_places               places near a point for a partner's editors to choose from, with
--                                       how many people saved each (a count, nothing personal).
--
-- Everything here is service role only, like the refresh it sits beside.

-- ── Photo calls per day ──────────────────────────────────────────────────────

alter table public.place_refresh_usage drop constraint place_refresh_usage_tier_check;
alter table public.place_refresh_usage
  add constraint place_refresh_usage_tier_check check (tier in ('basics', 'details', 'photos'));

comment on table public.place_refresh_usage is
  'Google calls per UTC day: refreshes per tier (basics, details), held to their daily budgets by claim_place_refreshes, and photo calls (photos) filled for a partner, held to theirs by reserve_place_photo_calls. Service role only.';

-- Reserves up to p_wanted photo calls from what is left of today's budget and returns how many it
-- reserved. Calls reserved at once take turns on today's count, so the budget holds. A budget of 0
-- reserves nothing.
create function public.reserve_place_photo_calls(p_wanted integer, p_daily_budget integer)
returns integer
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_day date := (now() at time zone 'utc')::date;
  v_used integer;
  v_take integer;
begin
  if coalesce(p_wanted, 0) <= 0 or coalesce(p_daily_budget, 0) <= 0 then
    return 0;
  end if;

  insert into public.place_refresh_usage (day, tier) values (v_day, 'photos')
  on conflict (day, tier) do nothing;

  select u.refreshes into v_used
  from public.place_refresh_usage as u
  where u.day = v_day and u.tier = 'photos'
  for update;

  v_take := greatest(least(p_wanted, p_daily_budget - v_used), 0);
  if v_take > 0 then
    update public.place_refresh_usage as u
    set refreshes = u.refreshes + v_take
    where u.day = v_day and u.tier = 'photos';
  end if;
  return v_take;
end;
$$;

-- ── Browsing places ──────────────────────────────────────────────────────────

-- Places within p_radius_m metres of a point, of any of p_categories (Google primary types; null for
-- all), nearest first or most saved first (p_sort 'saves'), a page of p_limit from p_offset. Reads the
-- stored rows only: nothing here calls Google.
create function public.partner_browse_places(
  p_lng double precision,
  p_lat double precision,
  p_radius_m double precision,
  p_categories text[],
  p_sort text,
  p_limit integer,
  p_offset integer
)
returns table (
  id uuid,
  name text,
  category text,
  types jsonb,
  location jsonb,
  rating numeric,
  rating_count integer,
  business_status text,
  saves bigint,
  distance_m double precision
)
language sql
stable
security invoker
set search_path = ''
as $$
  with
  origin as (
    select public.st_setsrid(public.st_makepoint(p_lng, p_lat), 4326)::public.geography as geog
  ),
  near as (
    select p.id, p.name, p.category, p.types, p.location, p.rating, p.rating_count, p.business_status,
           (select count(*) from public.saved_places as s where s.place_id = p.id) as saves,
           public.st_distance(p.geo_location, origin.geog) as distance_m
    from public.places as p, origin
    where p.geo_location is not null
      and public.st_dwithin(p.geo_location, origin.geog, p_radius_m)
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

-- ── Lockdown ─────────────────────────────────────────────────────────────────

revoke execute on function public.reserve_place_photo_calls(integer, integer) from public, anon, authenticated;
grant execute on function public.reserve_place_photo_calls(integer, integer) to service_role;

revoke execute on function public.partner_browse_places(double precision, double precision, double precision, text[], text, integer, integer)
from public, anon, authenticated;
grant execute on function public.partner_browse_places(double precision, double precision, double precision, text[], text, integer, integer)
to service_role;
