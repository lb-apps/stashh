-- Google place data for the local ops dashboard: refreshes per UTC day and tier, to set against their
-- budgets (which live in the backend's config, so the backend adds them), and the places to look at by
-- hand: ones Google no longer knows (NOT_FOUND) and ones that moved to a new place id, most saved first.
-- Days are UTC, like `place_refresh_usage`.

create function public.place_refresh_ops_stats(p_since timestamptz, p_limit integer default 50)
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with
  days as (
    select generate_series((p_since at time zone 'utc')::date, (now() at time zone 'utc')::date, interval '1 day')::date as day
  ),
  daily as (
    select day, tier, refreshes from public.place_refresh_usage
    where day >= (p_since at time zone 'utc')::date
  ),
  saves as (
    select place_id, count(*) as n from public.saved_places group by place_id
  )
  select jsonb_build_object(
    'today', jsonb_build_object(
      'basics', coalesce((select refreshes from daily where day = (now() at time zone 'utc')::date and tier = 'basics'), 0),
      'details', coalesce((select refreshes from daily where day = (now() at time zone 'utc')::date and tier = 'details'), 0)
    ),
    'series', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'bucket', d.day,
        'basics', coalesce((select u.refreshes from daily u where u.day = d.day and u.tier = 'basics'), 0),
        'details', coalesce((select u.refreshes from daily u where u.day = d.day and u.tier = 'details'), 0)
      ) order by d.day), '[]'::jsonb)
      from days d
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

revoke execute on function public.place_refresh_ops_stats(timestamptz, integer) from public, anon, authenticated;
grant execute on function public.place_refresh_ops_stats(timestamptz, integer) to service_role;
