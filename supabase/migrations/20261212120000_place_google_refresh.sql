-- A place's Google data kept current when someone looks at it, and the photos Stashh keeps.
--
--   places.google_basics_refreshed_at   when the Place Details Pro fields last came from Google: name,
--                                       status, category and types, Maps link, UTC offset, address,
--                                       location, moved place.
--   places.google_details_refreshed_at  when the Enterprise fields last came: rating, review count,
--                                       hours, phone, website, price. Null when they never did.
--   places.google_refresh_claimed_at    a refresh in flight; the place is not claimed again until the
--                                       claim is 5 minutes old.
--   places.google_missing_at            Google answered NOT_FOUND: the place id is obsolete. Asked
--                                       again at most every 30 days.
--   places.google_moved_place_id        Google says the venue moved to this place (the old one closed).
--   place_refresh_usage                 refreshes per UTC day and tier, held to the daily budgets.
--   place_photos                        the photos Stashh keeps, up to 8 per place, in the order shown.
--
-- There is no sweep. The API claims the places of a response it is serving (`claim_place_refreshes`)
-- and refreshes them behind it; nothing waits for Google. Everything here is service role only.

-- ── Places ───────────────────────────────────────────────────────────────────

alter table public.places
  add column if not exists google_basics_refreshed_at timestamptz,
  add column if not exists google_details_refreshed_at timestamptz,
  add column if not exists google_refresh_claimed_at timestamptz,
  add column if not exists google_missing_at timestamptz,
  add column if not exists google_moved_place_id text;

-- Every row's fields came from Google when it was created; the Enterprise ones only if its Place
-- Details call answered, and the Maps link comes from no other call.
update public.places
set google_basics_refreshed_at = created_at,
    google_details_refreshed_at = case when google_maps_uri is not null then created_at end
where google_basics_refreshed_at is null;

alter table public.places
  alter column google_basics_refreshed_at set default now(),
  alter column google_basics_refreshed_at set not null;

-- A new row's Enterprise fields are as fresh as the row when its Place Details call answered, which
-- the Maps link shows. The code that creates places stays unaware of these columns.
create function public.places_stamp_google_details()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.google_details_refreshed_at is null and new.google_maps_uri is not null then
    new.google_details_refreshed_at := now();
  end if;
  return new;
end;
$$;

create trigger places_stamp_google_details
before insert on public.places
for each row
execute function public.places_stamp_google_details();

comment on column public.places.google_basics_refreshed_at is
  'When the Place Details Pro fields (name, status, category, types, Maps link, UTC offset, address, location, moved place) last came from Google.';
comment on column public.places.google_details_refreshed_at is
  'When the Enterprise fields (rating, review count, hours, phone, website, price) last came from Google; null when they never did.';
comment on column public.places.google_refresh_claimed_at is
  'A refresh in flight. The place is not claimed again until this is 5 minutes old.';
comment on column public.places.google_missing_at is
  'Google answered NOT_FOUND for the place id: it is obsolete. Asked again at most every 30 days.';
comment on column public.places.google_moved_place_id is
  'The place Google says this venue moved to; the venue at this id is closed.';

-- ── Daily budgets ────────────────────────────────────────────────────────────

create table public.place_refresh_usage (
  -- UTC day.
  day date not null,
  tier text not null check (tier in ('basics', 'details')),
  refreshes integer not null default 0 check (refreshes >= 0),
  primary key (day, tier)
);

comment on table public.place_refresh_usage is
  'Google refreshes claimed per UTC day and tier, held to the daily budgets by claim_place_refreshes. Service role only.';

-- Of the given places, claims the ones due a refresh of this tier: refreshed more than p_stale_days
-- ago (or never), not claimed in the last 5 minutes, not found by Google in the last 30 days. Oldest
-- first, at most p_max and never more than what is left of the tier's budget today. Claims of one tier
-- take turns on today's count, so the budget holds when several responses claim at once. A budget or
-- maximum of 0 claims nothing.
create function public.claim_place_refreshes(
  p_place_ids uuid[],
  p_tier text,
  p_stale_days integer,
  p_max integer,
  p_daily_budget integer
)
returns table (place_id uuid, google_place_id text, name text)
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_day date := (now() at time zone 'utc')::date;
  v_used integer;
  v_take integer;
  v_ids uuid[];
  v_google_ids text[];
  v_names text[];
begin
  if p_tier is null or p_tier not in ('basics', 'details') then
    raise exception 'unknown refresh tier: %', p_tier;
  end if;
  if coalesce(p_max, 0) <= 0 or coalesce(p_daily_budget, 0) <= 0 or coalesce(cardinality(p_place_ids), 0) = 0 then
    return;
  end if;

  insert into public.place_refresh_usage (day, tier) values (v_day, p_tier)
  on conflict (day, tier) do nothing;

  select u.refreshes into v_used
  from public.place_refresh_usage as u
  where u.day = v_day and u.tier = p_tier
  for update;

  v_take := least(p_max, p_daily_budget - v_used);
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
    update public.place_refresh_usage as u
    set refreshes = u.refreshes + cardinality(v_ids)
    where u.day = v_day and u.tier = p_tier;
  end if;

  return query
  select c.place_id, c.google_place_id, c.name
  from unnest(v_ids, v_google_ids, v_names) as c (place_id, google_place_id, name);
end;
$$;

-- ── Photos ───────────────────────────────────────────────────────────────────

create table public.place_photos (
  place_id uuid not null references public.places (id) on delete cascade,
  -- Which Google photo this is: a hash of the photo's Google Maps link, which stays the same while
  -- its API name expires (of its author's link and size when Google gives no link).
  fingerprint text not null,
  -- Its place among the place's photos, from 0: the venue's own first.
  position smallint not null check (position >= 0),
  -- The file in the `place-photos` bucket.
  storage_path text not null,
  -- Google's original size, in pixels.
  width integer,
  height integer,
  -- The credit Google asks for wherever the photo shows.
  author_name text,
  author_uri text,
  -- The author carries the venue's name: the venue posted it.
  from_venue boolean not null default false,
  google_maps_uri text,
  stored_at timestamptz not null default now(),
  primary key (place_id, fingerprint)
);

comment on table public.place_photos is
  'Google photos Stashh keeps, up to 8 per place, stored the first time they are shown and kept in step by the refresh. Service role only; people get them through the API.';

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('place-photos', 'place-photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- ── Lockdown ─────────────────────────────────────────────────────────────────

alter table public.place_refresh_usage enable row level security;
alter table public.place_photos enable row level security;

revoke all on table public.place_refresh_usage, public.place_photos from anon, authenticated;
grant select, insert, update, delete on table public.place_refresh_usage, public.place_photos to service_role;

revoke execute on function public.claim_place_refreshes(uuid[], text, integer, integer, integer)
from public, anon, authenticated;

grant execute on function public.claim_place_refreshes(uuid[], text, integer, integer, integer)
to service_role;
