-- The daily refresh budgets go, now that the backend counts and limits Google calls per month
-- (20261214120000_google_monthly_limits.sql, live with release lb-apps/stashh#106).
--
-- The refreshes counted under the daily budgets are carried into google_api_usage first, so
-- December's monthly limits count them: basics → Place Details Pro, details → Place Details
-- Enterprise, photos → Place Details Photos.
--
-- Safe to run twice: the carry runs only while place_refresh_usage exists, and the drops skip what
-- is gone, so applying this after the same SQL was run by hand changes nothing.

do $$
begin
  if to_regclass('public.place_refresh_usage') is not null then
    insert into public.google_api_usage as g (month, sku, calls)
    select date_trunc('month', u.day)::date,
           case u.tier
             when 'basics'  then 'place_details_pro'
             when 'details' then 'place_details_enterprise'
             when 'photos'  then 'place_details_photos'
           end,
           sum(u.refreshes)::int
    from public.place_refresh_usage u
    group by 1, 2
    on conflict (month, sku) do update set calls = g.calls + excluded.calls;
  end if;
end $$;

drop function if exists public.claim_place_refreshes(uuid[], text, integer, integer, integer);
drop function if exists public.reserve_place_photo_calls(integer, integer);
drop function if exists public.place_refresh_ops_stats(timestamptz, integer);
drop table if exists public.place_refresh_usage;
