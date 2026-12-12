-- Menu data is service role only.
--
-- The menu tables were created without row level security, so the default grants let anyone holding
-- the public key read, change and delete every menu through the REST API. Only two clients use them,
-- both with the service role: the menus service (discovery, scraping, the ops endpoints) and the
-- backend's `GET /places/:placeId/menu`. People see menus through that endpoint, never the tables.
--
-- The same goes for `claim_menu_task`, the worker's queue claim, which anyone could call. Its
-- search_path is pinned too, like every other function's.
--
-- The menu images bucket stays public for reading files by URL. Its three storage policies are
-- dropped: they named no role, so anyone could upload or overwrite a file and list the bucket, and the
-- service role that does upload never needed them.

-- ── Tables ───────────────────────────────────────────────────────────────────

alter table public.place_menus enable row level security;
alter table public.menu_categories enable row level security;
alter table public.menu_items enable row level security;

revoke all on table public.place_menus, public.menu_categories, public.menu_items from anon, authenticated;
grant select, insert, update, delete on table public.place_menus, public.menu_categories, public.menu_items
to service_role;

-- ── Queue claim ──────────────────────────────────────────────────────────────

create or replace function public.claim_menu_task()
returns public.place_menus
language sql
volatile
security invoker
set search_path = ''
as $$
  update public.place_menus
  set status = 'discovering', updated_at = now()
  where id = (
    select id from public.place_menus
    where status = 'queued'
    order by created_at
    limit 1
    for update skip locked
  )
  returning *;
$$;

revoke execute on function public.claim_menu_task() from public, anon, authenticated;
grant execute on function public.claim_menu_task() to service_role;

-- ── Menu images bucket ───────────────────────────────────────────────────────

drop policy if exists "Public read access for menu images" on storage.objects;
drop policy if exists "Service role can upload menu images" on storage.objects;
drop policy if exists "Service role can update menu images" on storage.objects;
