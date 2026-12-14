-- Google API calls per month and SKU, and the monthly limits Stashh's background work stays inside
-- (owner, 2026-12-14: monthly limits, like Google's bill, not daily budgets).
--
--   google_api_usage                    every call the backend sends to Google, per SKU and Google's month:
--                                       the calendar month in US Pacific time, when Google's free usage
--                                       resets. It reads like the lines of Google's bill.
--   count_google_api_calls              counts a call made for people (recognition, the place screen's
--                                       photos). Never refused: what people see does not stop at a limit.
--   reserve_google_api_calls            reserves calls for background work within a monthly limit.
--   claim_place_refreshes_within_month  claim_place_refreshes held to the month's limit of the tier's SKU
--                                       (basics: Place Details Pro; details: Place Details Enterprise)
--                                       instead of a daily budget.
--   google_places_ops_stats             the months per SKU and the places to look at by hand, for ops.
--
-- Additive: claim_place_refreshes, reserve_place_photo_calls, place_refresh_usage and
-- place_refresh_ops_stats stay for the backend that runs before this release, and go after it.

-- ── Calls per month and SKU ──────────────────────────────────────────────────

-- The first day of Google's month for a moment: Google's free usage resets per SKU at midnight US
-- Pacific time on the 1st.
create function public.google_billing_month(p_at timestamptz)
returns date
language sql
stable
set search_path = ''
as $$
  select date_trunc('month', p_at at time zone 'America/Los_Angeles')::date;
$$;

create table public.google_api_usage (
  -- The first day of Google's month (google_billing_month).
  month date not null,
  -- Google's SKU, as its bill names it.
  sku text not null check (sku in (
    'text_search_pro',
    'nearby_search_pro',
    'place_details_ids_only',
    'place_details_pro',
    'place_details_enterprise',
    'place_details_photos'
  )),
  calls integer not null default 0 check (calls >= 0),
  primary key (month, sku)
);

comment on table public.google_api_usage is
  'Calls the backend sent to the Google Places API per month (US Pacific, as Google bills) and SKU. Calls made for people are counted by count_google_api_calls; background work reserves its calls within a monthly limit (reserve_google_api_calls, claim_place_refreshes_within_month). Service role only.';

-- Counts calls made for people. Never refused.
create function public.count_google_api_calls(p_sku text, p_calls integer default 1)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if coalesce(p_calls, 0) <= 0 then
    return;
  end if;
  insert into public.google_api_usage as u (month, sku, calls)
  values (public.google_billing_month(now()), p_sku, p_calls)
  on conflict (month, sku) do update set calls = u.calls + excluded.calls;
end;
$$;

-- Reserves up to p_wanted calls of p_sku from what is left of this month's limit and returns how many
-- it reserved; a reserved call is counted. Reservations take turns on the month's row, so the limit
-- holds when several run at once. A limit of 0 reserves nothing.
create function public.reserve_google_api_calls(p_sku text, p_wanted integer, p_monthly_limit integer)
returns integer
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_month date := public.google_billing_month(now());
  v_used integer;
  v_take integer;
begin
  if coalesce(p_wanted, 0) <= 0 or coalesce(p_monthly_limit, 0) <= 0 then
    return 0;
  end if;

  insert into public.google_api_usage (month, sku) values (v_month, p_sku)
  on conflict (month, sku) do nothing;

  select u.calls into v_used
  from public.google_api_usage as u
  where u.month = v_month and u.sku = p_sku
  for update;

  v_take := greatest(least(p_wanted, p_monthly_limit - v_used), 0);
  if v_take > 0 then
    update public.google_api_usage as u
    set calls = u.calls + v_take
    where u.month = v_month and u.sku = p_sku;
  end if;
  return v_take;
end;
$$;

-- ── Refreshes within the month ───────────────────────────────────────────────

-- Of the given places, claims the ones due a refresh of this tier: refreshed more than p_stale_days
-- ago (or never), not claimed in the last 5 minutes, not found by Google in the last 30 days. Oldest
-- first, at most p_max and never more than what is left of this month's limit for the tier's SKU,
-- which it reserves: each claimed place is one counted call. A limit or maximum of 0 claims nothing.
create function public.claim_place_refreshes_within_month(
  p_place_ids uuid[],
  p_tier text,
  p_stale_days integer,
  p_max integer,
  p_monthly_limit integer
)
returns table (place_id uuid, google_place_id text, name text)
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_month date := public.google_billing_month(now());
  v_sku text;
  v_used integer;
  v_take integer;
  v_ids uuid[];
  v_google_ids text[];
  v_names text[];
begin
  v_sku := case p_tier when 'basics' then 'place_details_pro' when 'details' then 'place_details_enterprise' end;
  if v_sku is null then
    raise exception 'unknown refresh tier: %', p_tier;
  end if;
  if coalesce(p_max, 0) <= 0 or coalesce(p_monthly_limit, 0) <= 0 or coalesce(cardinality(p_place_ids), 0) = 0 then
    return;
  end if;

  insert into public.google_api_usage (month, sku) values (v_month, v_sku)
  on conflict (month, sku) do nothing;

  select u.calls into v_used
  from public.google_api_usage as u
  where u.month = v_month and u.sku = v_sku
  for update;

  v_take := least(p_max, p_monthly_limit - v_used);
  if v_take <= 0 then
    return;
  end if;

  with due as (
    select p.id
    from public.places as p
    where p.id = any (p_place_ids)
      and p.google_place_id is not null
      and (p.google_refresh_claimed_at is null or p.google_refresh_claimed_at < now() - interval '5 minutes')
      and (p.google_missing_at is null or p.google_missing_at < now() - interval '30 days')
      and coalesce(
            case p_tier when 'details' then p.google_details_refreshed_at else p.google_basics_refreshed_at end,
            '-infinity'
          ) < now() - make_interval(days => greatest(p_stale_days, 0))
    order by coalesce(
               case p_tier when 'details' then p.google_details_refreshed_at else p.google_basics_refreshed_at end,
               '-infinity'
             )
    limit v_take
    for update of p skip locked
  ),
  claimed as (
    update public.places as p
    set google_refresh_claimed_at = now()
    from due
    where p.id = due.id
    returning p.id, p.google_place_id, p.name
  )
  select coalesce(array_agg(c.id), '{}'), coalesce(array_agg(c.google_place_id), '{}'), coalesce(array_agg(c.name), '{}')
  into v_ids, v_google_ids, v_names
  from claimed as c;

  if cardinality(v_ids) > 0 then
    update public.google_api_usage as u
    set calls = u.calls + cardinality(v_ids)
    where u.month = v_month and u.sku = v_sku;
  end if;

  return query
  select c.place_id, c.google_place_id, c.name
  from unnest(v_ids, v_google_ids, v_names) as c (place_id, google_place_id, name);
end;
$$;

-- ── Ops ──────────────────────────────────────────────────────────────────────

-- For the local ops dashboard: calls per SKU in this month and the p_months - 1 before it (the limits
-- live in the backend's config, so the backend adds them), and the places to look at by hand: ones
-- Google no longer knows (NOT_FOUND) and ones that moved to a new place id, most saved first.
create function public.google_places_ops_stats(p_months integer default 6, p_limit integer default 50)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with
  saves as (
    select place_id, count(*) as n from public.saved_places group by place_id
  )
  select jsonb_build_object(
    'month', public.google_billing_month(now()),
    'usage', (
      select coalesce(jsonb_agg(jsonb_build_object('month', u.month, 'sku', u.sku, 'calls', u.calls) order by u.month, u.sku), '[]'::jsonb)
      from public.google_api_usage u
      where u.month >= (public.google_billing_month(now()) - make_interval(months => greatest(p_months, 1) - 1))::date
    ),
    'missing', jsonb_build_object(
      'total', (select count(*) from public.places where google_place_id is not null and google_missing_at is not null),
      'items', (
        select coalesce(jsonb_agg(m order by m.saves desc, m.missing_since desc), '[]'::jsonb)
        from (
          select p.id, p.name, p.google_place_id, p.google_missing_at as missing_since, coalesce(s.n, 0) as saves
          from public.places p left join saves s on s.place_id = p.id
          where p.google_place_id is not null and p.google_missing_at is not null
          order by coalesce(s.n, 0) desc, p.google_missing_at desc
          limit p_limit
        ) m
      )
    ),
    'moved', jsonb_build_object(
      'total', (select count(*) from public.places where google_place_id is not null and google_moved_place_id is not null),
      'items', (
        select coalesce(jsonb_agg(m order by m.saves desc, m.name), '[]'::jsonb)
        from (
          select p.id, p.name, p.google_place_id, p.google_moved_place_id as moved_to, coalesce(s.n, 0) as saves
          from public.places p left join saves s on s.place_id = p.id
          where p.google_place_id is not null and p.google_moved_place_id is not null
          order by coalesce(s.n, 0) desc, p.name
          limit p_limit
        ) m
      )
    )
  );
$$;

-- ── Lockdown ─────────────────────────────────────────────────────────────────

alter table public.google_api_usage enable row level security;

revoke all on table public.google_api_usage from anon, authenticated;
grant select, insert, update, delete on table public.google_api_usage to service_role;

revoke execute on function public.google_billing_month(timestamptz) from public, anon, authenticated;
revoke execute on function public.count_google_api_calls(text, integer) from public, anon, authenticated;
revoke execute on function public.reserve_google_api_calls(text, integer, integer) from public, anon, authenticated;
revoke execute on function public.claim_place_refreshes_within_month(uuid[], text, integer, integer, integer)
from public, anon, authenticated;
revoke execute on function public.google_places_ops_stats(integer, integer) from public, anon, authenticated;

grant execute on function public.google_billing_month(timestamptz) to service_role;
grant execute on function public.count_google_api_calls(text, integer) to service_role;
grant execute on function public.reserve_google_api_calls(text, integer, integer) to service_role;
grant execute on function public.claim_place_refreshes_within_month(uuid[], text, integer, integer, integer)
to service_role;
grant execute on function public.google_places_ops_stats(integer, integer) to service_role;
