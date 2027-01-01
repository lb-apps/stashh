# API ↔ Screen Map

Which backend endpoints power each screen / user-flow, and the Swift `APIEndpoint` builder to call. A `—` builder means the route has no Swift builder yet (the web app uses it first).

**Source of truth (always check the live spec, this doc can drift):**
- Running Scalar UI: `/docs` · raw spec: `/openapi.json` (run backend: `cd backend && npm run dev`)
- Per-domain definitions: `backend/src/modules/<domain>/openapi.ts` + `routes.ts`
- Swift builders: [APIEndpoint.swift](../ios/Stashh/Core/Networking/APIEndpoint.swift) — call these via a `…Repository`, never `APIClient` directly.

All routes live under `/api/v1/`. Every response uses the envelope `{ ok, data, meta, error }`; auth is a Supabase JWT Bearer token. The web app calls the API straight from the browser; its origins are allowed by `WEB_ORIGINS` (CORS), every other origin is blocked.

### The saved place

`GET /places`, `GET /places/:id`, `GET /places/nearby`, `PUT|DELETE /places/:id/visit` and `GET /lists/:id/places` (as `place`) all return the same `SavedPlace`. Beyond the place's Google fields and your `notes` / `saved_at`, it carries:

- `category_group` — `coffee · food · bar · rooftop · sweets · bakery · wine · park · view · market · default`, derived from Google's types in one place (`places/mapper.ts`). Pin colour, icon and filter chip come from it, never from `category`.
- `utc_offset_minutes` — with `opening_hours` (local-time periods), enough to compute "open now".
- `list_ids` — your lists that hold the place.
- `visited_at` — when you marked it "Been there"; null otherwise.
- `source` — `{ url, type, thumbnail_url, author_username }` of the post it was found in; null when saved from search. `url` is null for a post shared in a DM.

With these the web app loads the library once (`GET /places?limit=100`, following `next_cursor`) and derives search, filters, scopes (Open now / To go / Been) and per-list maps on the client.

The Google fields are served as stored and refreshed behind the response when they are old: `GET /places`, `GET /places/nearby` and `GET /lists/:id/places` refresh the basics of the page they return (name, status, category, address, location; after 7 days); `GET /places/:id` also refreshes rating, hours, phone and website (after 90 days). Each kind stays inside a monthly limit of Google calls (`GOOGLE_MONTHLY_LIMIT_*`); the next read shows the fresh values, and no read waits for Google. Visiting and editing do not refresh.

## Discover, Map, Lists and Search (iOS tabs, web home)

| Need | Swift builder | Route |
|---|---|---|
| The whole library, page by page | `APIEndpoint.places(limit:cursor:…)` | `GET /places` |
| The lists | `APIEndpoint.lists()` | `GET /lists` |

Both apps load the library once and derive every screen from it: recently saved, near you, categories, neighbourhoods, search, filters, the map and each list's places. On iOS that is [LibraryStore.swift](../ios/Stashh/Core/Library/LibraryStore.swift), which also keeps the last library on the device, so the app opens full and works offline. Edits show at once and are taken back if the backend refuses them.

`GET /places/nearby` (`APIEndpoint.nearbyPlaces`) and `GET /library` (`APIEndpoint.library()`, whose counts run in Postgres) remain for callers that do not hold the library; no screen needs them.

## Place detail

| Need | Swift builder | Route |
|---|---|---|
| Single saved place | `APIEndpoint.place(id:)` | `GET /places/:id` |
| Place photo URLs (saved places only; `Cache-Control: private, max-age=86400`). `limit` photos from `offset`, plus `total`, how many the place shows: up to 8, the venue's own first. A photo's first showing is a billed Google call and is kept in Stashh's storage; after that it comes from storage. The web and iOS ask for 2, then the next 2 when the strip (on iOS also the full-screen gallery) reaches them, up to 8; iOS asks at 1600 px, so the gallery zooms into the same file | `APIEndpoint.placePhotos(id:offset:limit:maxWidth:)` | `GET /places/photos/:placeId` |
| "Been there" on / off | `APIEndpoint.setVisited(id:visited:)` | `PUT` / `DELETE /places/:id/visit` |

## Save / edit / remove a place

| Need | Swift builder | Route |
|---|---|---|
| Add one or more places | `APIEndpoint.addPlaces(body:)` | `POST /places` |
| Update notes | `APIEndpoint.updatePlace(id:body:)` | `PATCH /places/:id` |
| Remove a saved place | `APIEndpoint.deletePlace(id:)` | `DELETE /places/:id` |

If a place already exists for a Google Place ID, the server only links it to the user (no duplicate Places API call).

## Lists

| Need | Swift builder | Route |
|---|---|---|
| All lists | `APIEndpoint.lists()` | `GET /lists` |
| One list | `APIEndpoint.list(id:)` | `GET /lists/:id` |
| Create list | `APIEndpoint.createList(body:)` | `POST /lists` |
| Update list (title/emoji/cover) | `APIEndpoint.updateList(id:body:)` | `PATCH /lists/:id` |
| Delete list | `APIEndpoint.deleteList(id:)` | `DELETE /lists/:id` |
| Places in a list (paginated, each a full `SavedPlace`) | `APIEndpoint.listPlaces(listId:limit:cursor:)` | `GET /lists/:id/places` |
| Add place to list | `APIEndpoint.addListPlace(listId:placeId:)` | `POST /lists/:id/places` |
| Remove place from list (iOS: touch and hold a place on the list page, or untick the list in "Save to a list"; the entry id comes from `GET /lists/:id/places`) | `APIEndpoint.removeListPlace(listId:listPlaceId:)` | `DELETE /lists/:listId/places/:listPlaceId` |

A list's `cover_category` (one of the `category_group` values, or null) picks its cover art; set it on `POST` / `PATCH /lists`.

## Recognition flow (Instagram or TikTok link → places)

The core feature. Async: enqueue → poll → review → save the chosen places.

Accepted sources: Instagram Reel/Post/Story URLs and TikTok video URLs. The worker
routes by platform in `source-content.ts`; `source_type` comes back as `reel`,
`post`, `story`, or `tiktok`. `instagram_username` is only populated for Instagram
sources, since an @handle on TikTok is a TikTok handle.

| Step | Swift builder | Route |
|---|---|---|
| 1. Enqueue from a source URL | `APIEndpoint.createRecognition(sourceURL:)` | `POST /recognitions` |
| 2. Poll task status (with live `stage`) | `APIEndpoint.recognitionStatus(id:)` | `GET /recognitions/:id` |
| 3. Fetch result by result id | `APIEndpoint.recognitionResult(resultId:)` | `GET /recognitions/result?id=` |
| 4. Save the chosen places | `APIEndpoint.addPlaces(body:)` | `POST /places` with `source: "recognition"` |
| 5. Mark the result handled (optional) | `APIEndpoint.commitRecognition(id:)` | `POST /recognitions/:id/commit` |
| Share sheet (`StashhShare`): enqueue and save what is found (`save_places: true`) | `APIEndpoint.createRecognition(sourceURL:)` | `POST /recognitions` |
| Analyses under way, on home (`AnalysisStore`; from the share sheet and from DMs) | `APIEndpoint.recognitions(limit:)` | `GET /recognitions?limit=` |
| Recent scans, from the profile (`ScansScreen`): each post with the places found or why there are none | `APIEndpoint.recognitions(limit:)` | `GET /recognitions?limit=` |
| Latest recognitions ("From your reels", "Last pulled in") | `APIEndpoint.recognitions(limit:)` | `GET /recognitions?limit=` |

**Committing saves nothing.** Places reach the library only through `POST /places` (step 4), which also records the recognition as each place's `source`. Recognitions sent over Instagram DM skip steps 3–5: the worker saves everything they find to the sender's library before the task completes (`options.auto_save`).

Task status lifecycle: `queued → processing → completed → committed` (also `failed/expired/cancelled`). While `processing`, `stage` moves `fetching → analyzing → matching → saving`; the web app's four progress steps map onto it.

**Paying for it.** Step 1 reserves the plan's daily allowance or, once that is used up, one credit (`charge`, `charge_status` on the task). With neither left it is `429 RECOGNITION_QUOTA` and nothing is created; `error.details` says the plan, the limit and `next_free_at`. When the task ends it is `charged` only if it found a place, otherwise `released` (free).

## Plan and credits

| Need | Caller | Route |
|---|---|---|
| Plan, free analyses left today, next free one, credits, tasks; each plan's allowance | web and iOS (profile, Premium sheet); `APIEndpoint.billing()` | `GET /billing` |
| Premium without payment, while the owner allows it | web (Premium sheet) | `POST /billing/mock-purchase` |
| The plan right after a purchase (re-read from RevenueCat) | web and iOS (Premium sheet; iOS also after a restore and after the manage sheet); `APIEndpoint.syncBilling()` | `POST /billing/sync` |
| A subscription bought, renewed, cancelled or expired | RevenueCat (its webhook `Authorization`) | `POST /webhooks/revenuecat` (outside `/api`) |
| Credits left after a credit-paid analysis | DM service (service token) | `GET /internal/v1/users/:userId/billing` |
| Numbers, settings, a person's plan and credits | ops dashboard (service token) | `/internal/v1/ops/billing/*` |

Rules live in the database (`supabase/migrations/…_billing.sql`): `billing_settings` (one row, from ops), `billing_accounts` (plan, balance), `credit_ledger` (append-only, idempotent per `(user, reason, ref)`). The first list (anywhere) and the first visit to the web app earn their task's credits once.

A bought Premium has one writer: `BillingService.syncFromRevenueCat`, which reads the person's subscriptions from RevenueCat API v2 and writes the plan they give now. The web calls it through `/billing/sync` when a purchase resolves; RevenueCat's webhook calls it for every change after that. Prices come from RevenueCat's `default` offering through `@revenuecat/purchases-js`, only where `NEXT_PUBLIC_REVENUECAT_API_KEY` is set; elsewhere the Premium sheet stays the fake door (or the owner's mock purchase).

**On iOS** the same offering is sold through the App Store (`RevenueCatShop`, behind the `PremiumShop` protocol; the customer id is the Supabase user id, set only after sign-in). Without `RevenueCatAPIKey` in `ios/Config/<Env>.plist` nothing is for sale: the profile shows the plan and no way in. A purchase the backend does not show within a few seconds is left to the webhook. To try purchases without App Store Connect, put a RevenueCat **Test Store** key (`test_…`) in `Staging.plist`; never in `Production.plist`, where the SDK refuses it.

## Profile

| Need | Swift builder | Route |
|---|---|---|
| Name, Instagram username, photo, joined date, saved count | `APIEndpoint.me()` | `GET /me` |
| Set or remove the photo (raw image body, kept as a 640 px square JPEG) | `APIEndpoint.setPhoto(jpeg:)` / `.removePhoto()` | `PUT` / `DELETE /me/photo` |

## Web sign-in (DM link)

Everyone who writes to @stashh.me on Instagram is a Supabase user already (`channel_identities`). The web app signs them in with a personal link the DM service sends: `<WEB_APP_URL>/a/<code>` (default `https://stashh.me/app/a/<code>`). It never expires and opens the map every time, until the person is erased. `?next=premium` opens the Premium sheet instead (the DM's reply when the free analyses run out). The redeem response's `reward` is set on the first visit, which earns the `first_web_visit` task.

| Step | Caller | Route |
|---|---|---|
| Mint a link for a user | DM service (service token) | `POST /internal/v1/users/:userId/sign-in-links` |
| Redeem the code, get a magic-link `token_hash` | web app's server (service token) | `POST /internal/v1/sign-in-links/redeem` (`client: "ios"` when the page hands it to the app: no reward) |
| The same for the iOS app: no service token, no reward | iOS app (nobody signed in yet) | `POST /api/v1/auth/sign-in-links/redeem` |
| Turn the token into a session | browser; iOS app | `supabase.auth.verifyOtp({ token_hash, type: "magiclink" })`; `AuthManager.signIn(tokenHash:)` |

In the iOS app the link opens the app directly when it is tapped outside Instagram (a universal link: `/.well-known/apple-app-site-association`, `/app/a/*` only). Instagram's own browser never follows a universal link, so there the page itself hands over (`web/lib/platform/ios-app.ts`): it opens the app's URL scheme (the bundle id) with a one-time `token_hash`, never the link's code. It tries only where the app is known to be: the link carries `?in=app` (the DM's reply to "uygulama" or "app"), or the app has opened from that browser before (cookie `stashh_ios_app`). "Web'de devam et" signs in on the web and forgets the app. The welcome screen also takes a pasted link.

The DM reply to every recognition carries a "Haritanda aç" button with a fresh link; writing "harita" or "link" gets one on demand.

## MYD Guides (partner site, server to server)

My Dora Hotel's guide site builds its pages from Stashh's raw place data; every word on them is MYD's own. Its server calls `/partner/v1` with a partner token (`PARTNER_API_TOKENS`), never a user JWT or an internal token, and rebuilds on a schedule rather than per visit.

| Need | Route |
|---|---|
| Find places to write about: near the hotel, by Google type, nearest or most saved first | `GET /partner/v1/places/browse?latitude=…&longitude=…&radius_m=…&category=cafe,coffee_shop&sort=saves` |
| The chosen places' cards: name, category, address, location, rating and review count, price, status, hours with UTC offset, Maps, website, phone, Instagram, when details were last refreshed, the place's tips, kept photos with credits | `GET /partner/v1/places?ids=<id>,<id>,…` (at most 50; unknown ids left out) |

Browsing reads stored rows only. Reading places by id serves them as stored and keeps them current behind the response: details after 30 days instead of 90 (`PLACE_PARTNER_DETAILS_STALE_DAYS`), and their photos are kept without a view, until the month's photo limit is reached (`GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_PHOTOS`). Walking times, neighbourhoods like Moda, open now, and all text are worked out or written on MYD's side.
