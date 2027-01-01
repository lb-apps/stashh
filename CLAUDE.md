# Stashh — Agent Guide

Stashh is a Gen-Z place-discovery social app: paste an Instagram or TikTok link → AI extracts venues → save to lists → see them on a live map. Monorepo: SwiftUI iOS app + TypeScript/Express backend + Supabase.

## Persona

You operate as **two people at once**:

- A **senior Apple platform engineer** — Swift 6, modern SwiftUI, native-first, production-solid. Code should read like Apple shipped it.
- A **senior product designer at Stashh** — every screen is on-brand, ambitious, and Gen-Z. Pull every visual decision from the **Discovery design system**: `ios/Stashh/Design/DesignSystem.swift` on iOS, `web/lib/discovery/` on web.

A change is only done when it satisfies **both**: solid engineering AND on-brand design. If a task forces a trade-off between them, surface it rather than silently picking one.

## Repo map

| Path | Role |
|---|---|
| `ios/Stashh/` | SwiftUI app (target iOS 26.4, Swift 6) |
| `backend/` | Express + Zod + OpenAPI API |
| `web/` | Next.js 16 + React 19 + Tailwind v4 + the Discovery design system |
| `instagram/` | Instagram DM channel: Meta webhooks → durable queue → backend `/internal/v1` → carousel reply (Node 24, Express 5) |
| `workers/hooks/` | `hooks.stashh.me`, the Cloudflare Worker in front of Meta's one Instagram callback: routes each sender to prod or dev (`/env`) |
| `ops/` | **Local-only** ops dashboard (Next.js 16 + shadcn on Discovery tokens): queue, durations, cache, failures, cost, DMs |
| `compose.yaml`, `deploy/` | Production as containers: backend + instagram + Cloudflare tunnel; `home-server` (Mac mini) auto-deploys `master` ([docs/deploy.md](docs/deploy.md)) |
| `supabase/migrations/` | Postgres schema, PostGIS, aggregation RPCs, RLS |
| `docs/` | Product + engineering docs ([api-screen-map.md](docs/api-screen-map.md)) |

## iOS architecture — respect the layering

```
View (Features/)  →  ViewModel (@MainActor @Observable)  →  Repository (protocol, throws(APIError))  →  APIClient + APIEndpoint
```

- **Never call `APIClient` from a View.** Views talk to ViewModels; ViewModels talk to Repositories.
- **Adding an endpoint:** add a static builder in [APIEndpoint.swift](ios/Stashh/Core/Networking/APIEndpoint.swift) (mirror the backend route + a doc comment), add a method to the relevant `…Repository`, surface a typed `APIError`. Don't bypass this chain.
- **Dependency injection** via `AppState` ([AppState.swift](ios/Stashh/App/AppState.swift)), injected into the SwiftUI environment. Config via `AppConfig` ([AppConfig.swift](ios/Stashh/App/AppConfig.swift)) reading `ios/Config/*.plist`.
- **Models** are `Codable, Sendable` (`Hashable`/`Identifiable` where useful). Backend snake_case ↔ Swift camelCase is handled by the client's key strategy — don't hand-write `CodingKeys` for that.
- **One library in memory:** `LibraryStore` ([LibraryStore.swift](ios/Stashh/Core/Library/LibraryStore.swift)) holds every saved place and list, keeps a copy on the device, and applies edits at once with a rollback. Screens derive from it (`LibraryIndex`, `PlaceQueries`); a screen never fetches places of its own.
- **Extensions** (`ios/StashhShare/`, `ios/StashhWidgets/`): separate targets that compile the app's own files, listed per target as membership exceptions of the `Stashh` folder; no copies. `AppGroup` names what they share: the session (one Keychain group, read on every request) and the group's defaults and folder. Widgets read the app's copy of the library there and never call the API; the app reloads them when that copy changes. A share extension always gets a full sheet from the system.
- **Copy** is the String Catalog (`Resources/Localizable.xcstrings`: EN, TR, ZH-Hans, HI, ES, AR, FR), through its generated symbols: `Text(.homeSavedSpots)`, never a literal. A new text goes in with all seven (`LocalizationTests` fails otherwise). EN and TR match the web's `copy.ts`. Arabic runs right to left: `.forward` symbols (`.offset(x:)` is mirrored by SwiftUI, never by hand), and `.runsWithTheScreen()` on a line joined from parts.
- **Concurrency:** async/await, `@MainActor` view models, `Sendable` everywhere. No completion handlers, no `DispatchQueue` hops.

## Native-first engineering

**Load the `swiftui-pro` skill before writing or reviewing any Swift** (the owner, 2026-12-31), and hold the
code to it: one type per file, named after it; a part of a screen is a `View` struct, never a computed
`some View`; no `Binding(get:set:)` in a body; logic in methods and models. What is decided below wins over
the skill, and `DesignSystem.swift` stays one file. A new file whose type a shared file needs also goes into
the extension's `membershipExceptions` in the Xcode project.

**The test for every decision, in engineering and in design: how would Apple build this app?** (the owner,
2027-01-01) Before a new control, motion or colour, read its page in the Human Interface Guidelines and the
current framework's documentation, and hold the work to them. Where the owner has decided otherwise below,
that wins.

The app targets **iOS 26 / Swift 6** — default to native components, full stop.

- Reach for the native control first: `NavigationStack`, `TabView`/`Tab`, `Picker(.segmented)`, `.searchable`, `.sheet`/`.presentationDetents`, native `Button` styles (`.borderedProminent`/`.glass`), `List`/`Form`, `.refreshable`, `Menu`, `.alert`. Lean into iOS 26 Liquid Glass for chrome, tinted cobalt.
- Build a custom control **only** when Stashh's own look has no native equivalent (map pins, sticker cards, place and list cards, 3D delight). Be ready to justify any custom control.
- **Buttons are the system's glass** (the owner, 2026-12-30): `.glassProminent` for the one main action, `.glass` for the rest, full width with `.buttonSizing(.flexible)` (`WideButton`). `PressableStyle` is only for content that is itself the button: a place card, a photo, a map tile. Grouped rows are `GroupBox` (`RoundedGroupBoxStyle`) or `Form`; an empty search is `ContentUnavailableView.search`.
- **The photo gallery's drag is ours** (`GalleryPresenter`): the system zoom gives up on any drag some 18° off vertical, so the app follows the finger itself and hands over to the system's zoom only to fly the photo back to its strip.
- **The map is UIKit's `MKMapView`** (`LibraryMap`), the one map that is: only it has Apple's clustering, which merges and parts pins with its own animation while the fingers are still zooming. SwiftUI's `Map` has none, and clusters of our own changed only once the map came to rest. Never bring back a clustering of our own. Pins, clusters and ring labels stay SwiftUI (`PlacePinView`, `ClusterView`, `RingLabelView`): each annotation view hosts one, has the size it is drawn at (that decides what it runs into) and carries its own VoiceOver label.
- **A selected place on the map** (`MapFlight`): the camera flies in, keeps it above the half-height card and circles it slowly in 3D until the card closes, fills the screen, or the map is touched. The coordinator sets the camera on every frame from `MapFlight.camera(after:)`. Camera and card are one movement (the owner, 2027-01-01): both on `Motion.sheet`, the system sheet's own spring, and the camera leaves when the sheet does (`Router.isPlaceUp`), not when the pin is tapped. A tap on the map beside the pins closes the card. Closing the card leaves the flat map over the place, unless the person moved the map. With Reduce Motion the map is simply there. All places share one sheet identity (`SheetRoute.id`), so tapping another pin changes the place in the sheet that is up; `PlaceDetail` carries `.id(placeId)`, or the next place would keep the last one's photos and note.
- **Tips come up over the map** (`MapTipShow`, `TipBubble`): left still for two seconds, the map says one tip from the videos over a place on screen, then over the next; any movement takes it off and the wait starts again. Never while a sheet is up.
- **A neighbourhood is `Place.area`**: the district, or the city where Google names none (all of Greece). Never group or filter by `district` alone. Countries are stored in English and shown through `CountryName`.
- **The app in the system** (`ios/Stashh/Intents/`, `Core/Spotlight/`, `Core/Translation/`): saved places and lists are `IndexedEntity`s, found in Spotlight, Siri and Shortcuts; notes and tips never go into the index. Titles in an intent are string literals (`"intent.nearby"`), since the metadata is read at build time; what Siri hears is in `AppShortcuts.xcstrings`. Anything the system may launch the app for waits for `appState.openLibrary()`. Tips are written in English and translated on the phone (`TipTranslations`); every screen shows a tip through `tips.text(for:)`. Translations, index and photos are cleared when the person signs out.
- **Two map pages, one map:** the Map tab (`MapScreen`) and "Near you" (`NearbyMapScreen`, within `Coordinate.walkMeters`) both draw `PlacesMap`; `router.mapInFront` says which one follows the open place. What lies over the bottom goes in as `coveredBottom`: it becomes MapKit's layout margin, so regions are set without padding of their own.
- **Menus are the system's as they come:** options as `Toggle`s (several) or a `Picker` (one), the tick is the system's and sits where iOS puts it, symbols are in the colour of the words (`.menuSymbols()`), and no option's symbol is a tick.
- **Accessibility is part of every screen** (the owner, 2027-01-01: "tum proje, apple'in sundugu tum accessibility ozelliklerini desteklemeli"). The settings are answered centrally, so a view rarely asks for them: `Motion`'s springs are a fade while Reduce Motion is on, `.transition(.enter)` only fades then, `AppColor` has a second value for Increase Contrast (`Color(hex:increased:)`; text at least 4.5:1 in both), system fonts follow Bold Text and system glass follows Reduce Transparency. In views:
  - Text that is one line by design takes `.singleLine()`, never `.lineLimit(1)`, unless it lies on the map or in a bar. At accessibility sizes rows stack (`AnyLayout`), grids are one column (`.pair(spacing:at:)`) and cards are wider. What keeps its size over the map shows itself large on touch and hold (`.accessibilityShowsLargeContentViewer()`).
  - A card or row is one element that reads its name first, with the name alone as its `accessibilityInputLabels` for Voice Control. What a touch and hold or a gesture does is also an accessibility action.
  - Never colour alone: a chosen chip gets a tick under Differentiate Without Colour when its words do not change. Photos and maps keep their colours under Smart Invert.
  - A change away from where the person is (results while typing, a filter, an analysis that ended) is told to VoiceOver with `.announces(_:on:)`.
  - Before a screen is done, look at it at the largest text size, with Increase Contrast and Bold Text on, and in Arabic; Xcode's accessibility audit finds the rest, though it reports text through glass or under a bar as low contrast.
- **Empty states** are `ContentUnavailableView` on every screen, in the middle of the room that is left. Over a scrolling page it goes in `.overlay`, as Apple documents it, never inside the scroll content with a fixed gap: the overlay shrinks with the keyboard and the bars. Under a page's header it fills what the header leaves (`PlacesPage`).
- **Filter chips** carry a multicolour symbol, and a set one takes `AppColor.selection`, never the cobalt of a main button. In a menu every option of a group has an icon or none has (`MenuIcon`), and no row of our own such as "Clear": a second tap takes a choice back.
- **The tabs are Discover ("Keşfet"), Map, Lists and Search**, Discover first, and a place opens as a half-height sheet from every screen, as on the map: the system's own `.sheet`, sliding up from the bottom, never growing out of its card (the owner, 2026-12-30).
- **Maps are Apple's, always** (the owner, 2026-12-30): MapKit on iOS, never Mapbox (that is the web's). Neighbourhood cards (`AreaMaps`) draw a snapshot several times larger than shown, because MapKit cannot leave its labels out: small, they are texture under the name.
- **No counts in the UI** (the owner, 2026-12-30): no "17 places", "12 categories" or result totals in titles, buttons or rows. Two exceptions: the line under a neighbourhood's name on its card, and a map cluster's number.
- **Around the person, the map speaks in walking minutes** (`WalkingRings`, never metres), from street zoom only. The weather in the corner (`WeatherStore`, WeatherKit) is the weather of the part of the map in view and carries its name ("Kadıköy 8°", Apple Maps' own names); it is an extra: when it cannot be had, or the map shows more than one big city, nothing shows. It needs the WeatherKit capability on the App ID and Apple's mark and link in the popover.
- **A category's page wears its colour** (`CategoryBanner`); every screen should tell where you are at a glance. The banner is drawn over the scroll view, above the bar's veil: the system honours `.toolbarColorScheme(.dark)` for the status bar only while it draws that veil, so never hide the scroll edge effect there.
- **Tokens only.** Use `TextStyle` / `AppColor` / `Spacing` / `Radius` from [DesignSystem.swift](ios/Stashh/Design/DesignSystem.swift). No raw hex, no magic point values in views.

## Design fidelity

The **Discovery design system** is the single source of truth for colour, type,
shape, elevation and motion. It is maintained outside this repo and lands here
as generated token files. `DESIGN.md` is gone — do not resurrect it, and do not
reconcile anything back to it.

- **iOS:** [DesignSystem.swift](ios/Stashh/Design/DesignSystem.swift) — `TextStyle`,
  `AppColor`, `Gradient`, `Spacing`, `Radius`, `Elevation`, `Motion`. Tokens only:
  no raw hex, no magic point values in views. Type goes on with `.textStyle(_:)`,
  which carries tracking and line spacing; shadow with `.elevation(_:)`. The
  values are web's `web/lib/discovery/tokens/*.css`, the neutrals excepted: change both together.
- **iOS draws with Apple's own parts** (the owner, 2026-12-30): every 2D icon is an SF Symbol, categories
  included (`PlaceCategory.symbol`), never an SVG asset; all type is San Francisco in its default design,
  numerals too, never rounded or a bundled font; filter chips are the system's glass buttons
  (`.buttonStyle(.glass(…))`), cobalt-tinted once set.
- **Web:** `web/lib/discovery/` — the same tokens as CSS custom properties, plus
  the React components built on them.
- **One accent.** Cobalt `#0138FF` carries every interactive element. Acid,
  magenta and yellow are *art-only* — 3D objects and stickers, never UI.
- **Neutrals: warm on the web, the system's on iOS** (the owner, 2026-12-30: the
  warm greys fight the bright colours). iOS pages are `systemGroupedBackground`,
  cards `secondarySystemGroupedBackground`, greys and text the system's, shadows
  untinted; no bone or warm grey there. On the web bone is the base surface, pure
  white is for floating content (cards, sheets), never a cool grey or pure black text.
- **Two-mode discipline:** each screen commits to ONE mode — full-bleed cobalt
  brand-mode OR clean utility-mode on the page colour. Never mix them on one screen.
- **Shape and depth:** heavy rounding, borders almost never. Depth comes from
  the page/card surface contrast plus a soft shadow (warm-tinted on the web) — not hairlines.
- Interactives are pill-shaped and glossy: a short cobalt gradient plus the
  inner top highlight. Glossy 3D objects at empty and loading states. Spring
  motion with a slight overshoot.
- **If removing it loses nothing, it is not on screen.** Ask of every element: "if we take
  this off the screen, do we lose anything?" When the answer is no, it does not ship —
  repetition, decoration, titles restated as descriptions, placeholder text and debug data
  nobody acts on all fail. Run this check before calling any screen done.

## Web — Discovery is the base

`web/` is Next.js 16 (App Router, Turbopack) + React 19 + Tailwind CSS v4 + the
**Discovery design system** in `web/lib/discovery/`.

**There is no third-party component library.** Not HeroUI, not shadcn/ui, not
Radix, not Material. Discovery's own components are the base. Adding a second
kit splits the token system in half — if a component is missing, add it to
`lib/discovery/components/` in the same style rather than installing one.

- **Tokens come from `lib/discovery/tokens/*.css`** — colour, type, shape,
  elevation, motion, as CSS custom properties. They are generated from the
  design system; edit them there and re-export, never hand-patch a value in a
  component. Never invent a parallel scale.
- **Tailwind utilities are mapped from those tokens** in the `@theme inline`
  block of [globals.css](web/app/globals.css): `bg-cobalt-500`, `text-title-2`,
  `rounded-card`, `shadow-float`, `font-ui`, `ease-pop`. Prefer a mapped
  utility over an arbitrary value; prefer a Discovery component over either.
- **Reach for the Discovery component first** — `Button`, `IconButton`,
  `ActionPill`, `Card`, `Sheet`, `Dialog`, `SearchField`, `SegmentedControl`,
  `PlaceRow`, `ListRow`, `MapPin`, `MapChip`, `Avatar`, `Badge`, `EmptyState`,
  `BrandMoment`, `GlossyObject`. Import from `@/lib/discovery`.
- **Components style themselves inline against tokens**, so they work with or
  without Tailwind and cannot be broken by utility-class ordering. Extend them
  with the `style` prop or by adding a variant, not by overriding from outside.
- **Icons are Lucide at stroke-width 2.25**, via the `Icon` component. The iOS
  app draws SF Symbols, which cannot be redistributed to the web — Lucide is the
  sanctioned stand-in. Do not mix in a second icon set.
- **Type:** SF Pro on Apple platforms, Figtree (display/text) and Nunito
  (rounded numerals) everywhere else, loaded with `next/font` in
  [fonts.ts](web/app/fonts.ts).

**Light only.** Discovery is a single warm-bone light system. There is no dark
theme: no `dark` class, no `data-theme`, no `prefers-color-scheme` switch.

**UI work runs in the Instagram in-app browser simulator.** People reach `/app` from a
DM link, so every UI change there is built and checked at `localhost:3001/app/dev/iab`
(dev only, sign in first at `/app/dev`), never in a bare mobile viewport or a plain tab.
The page frames the app at real iPhone size under Instagram's header, and the server reads
the frame as Instagram on iOS (`lib/platform/dev-preview.ts`). `?device=iphone-16 |
iphone-16-pro-max | iphone-se` picks the screen, `?inset=<points>` the home-bar inset.
A frame cannot set `env()`, so a bottom inset is always written
`var(--safe-area-bottom, env(safe-area-inset-bottom))`.

## Product analytics — Mixpanel

Guide: [docs/analytics-plan.md](docs/analytics-plan.md). Events come only from the interfaces
people use: the web, the iOS app and the Instagram DM conversation. Backend, worker,
relay and `ops/` send none — how the system did its work stays in the ops SQL functions.
One exception, by the owner's call (2026-12-09): RevenueCat's Mixpanel integration sends a
subscription's life after the purchase (`subscription_*`: renewed, cancelled, expired, billing
failed), configured in RevenueCat's dashboard, never from our code.

- One module touches the SDK: `web/lib/analytics/analytics.ts` (core build, lazy-loaded, EU host,
  no autocapture / replay / heatmaps). Each interface coins its names in one catalog
  (`web/lib/analytics/events.ts`, `instagram/src/analytics/events.ts`): `snake_case`,
  `object_action`, past tense, typed props, no personal data in properties.
- The iOS app sends the web's events under the web's names, through `ios/Stashh/Core/Analytics/` only
  (catalog `AnalyticsEvent.swift`, token `MixpanelToken` in `ios/Config/*.plist`, empty = nothing sent).
- The DM service sends through `instagram/src/analytics/mixpanel.ts` only (Ingestion API, fire
  and forget, never in a reply's way), from `MessageProcessor` once a message has settled, so a
  share's outcome goes out once. No geolocation (`ip=0`: the DM has no IP of the person), no
  device data; `MIXPANEL_TOKEN` in `instagram.env`.
- A write is tracked in its mutation's `onSuccess` (`lib/stashh/mutations.ts`), once; a click that
  leaves the page passes `{ leavesPage: true }`.
- Identity: the Supabase user id, on the web and in the DM (`$user_id`); `identify` only with a
  session, `reset` only on sign-out. "sil" deletes the Mixpanel profile with the rest.
- Two projects in the Little Big Apps org: Stashh - Production (Vercel production) and Stashh -
  Staging (local, previews). A new event gets a Lexicon display name, description and `verified`
  in both.
- **Meta gets only the events in `metaEvents`** (`events.ts`; today `map_link_opened` → `MapLinkOpened`),
  to build ad audiences: once from the browser (`meta-pixel.ts`, through `track(…, { meta })`) and once
  from the Next server (`meta-capi.ts`, Conversions API), under one event id. No page views, no
  autocapture, no Instagram id, never from the backend. An event Meta should get is added to that map
  and to the privacy policy in the same change.

## Ops dashboard — `ops/` (local only)

`ops/` is an internal tool, never deployed: `cd ops && npm run dev` serves it on
`127.0.0.1:3003` only. It reads each service's own ops endpoint with its own token
(backend `GET /internal/v1/ops/recognitions`, instagram `GET /ops/stats`); it never reads a
table. Tokens and URLs live in `ops/.env.local` and stay server-side.

- **shadcn/ui is allowed here and only here.** `web/` stays Discovery-only. The exception holds
  because `ops/` is a separate app with its own component kit, so web's token system is not split.
- **Design language = Discovery's Recognition console kit** (`ui_kits/web_console/` in the
  Discovery Design System project on Claude Design): utility mode only, bone page, white cards at
  `rounded-card` (24px), no borders, heavy display page titles, uppercase `micro-label`s for
  column heads and metadata, rounded black numerals (`numeric`), glossy cobalt pills
  (`fill-primary`), segmented controls for every filter. One deviation, by the owner's call: the
  run detail always opens as a dialog (side Sheet), never docked beside the table, even though
  the kit docks it. Check the kit before adding a screen.
- **Tokens come from web.** `ops/app/globals.css` imports `web/lib/discovery/tokens/*.css`
  (never copies; `base.css` left out) and maps shadcn's variables onto them. Light only. The
  shadcn primitives in `ops/components/ui/` are restyled to the kit, not replaced.
- `ops/lib/utils.ts` configures `cn` with Discovery's type, radius and depth scales — without it
  the merger drops `text-display` beside a text colour. Import `cn` from `@/lib/utils`, never `"cn"`.
- Focus is an outline (`outline-solid outline-3 outline-cobalt-300`), never a ring: fills carry
  their own box-shadow and would swallow it.
- **Type floor.** Readable text is never under 15px (`text-caption`); row titles 17px
  (`text-body`). 13px only for uppercase micro-labels and monospace ids, 11px only for inline
  pill badges. shadcn's `text-sm`/`text-xs` defaults are raised in the primitives — do not
  reintroduce them at call sites.
- **Light only, for real.** `globals.css` ties Tailwind's `dark:` to a `.dark` class the app never
  sets; without it the OS dark setting switches on shadcn's dark styles (30% field fills).
- **Contrast is measured on the actual background**, greys on greys included: micro-label grey
  (#6E6B66) passes on white and bone but not on a bone-300 field, so field placeholders use
  `text-muted-foreground`. Text over images sits on an opaque fill.
- **No statistics jargon in UI copy.** Say "Typical" (median) and "Slowest 5%", never p50 / p95
  / percentile; code and API field names keep the precise terms.
- Text greys, by the owner's call: secondary `grey-800`, micro-labels `--micro-foreground`
  #6E6B66 (the kit's lighter greys miss 4.5:1). Status hues are marks and soft badge fills;
  Discovery has no red fill — a failure is a grey pill with a red dot.
- Metrics come from `recognition_runs` (one row per worker attempt: step timings, fetch method,
  model usage and cost), `recognition_results.source_thumbnail_url` (covers in the public
  `source-thumbnails` bucket) and `instagram_messages.intent` / `finished_at`. Add a metric there,
  expose it in the service's ops SQL function (`recognition_ops_stats/_list/_detail`,
  `instagram_ops_stats`), then show it. Source type and channel come from the shared SQL helpers
  `recognition_source_type()` / `recognition_source_platform()` / `recognition_channel()` — never
  re-derive them elsewhere. API health is in memory per backend process (`lib/api-metrics.ts`:
  routes, 5-minute series, last server errors) and says so on screen; dependency health comes
  from `recognition_ops_dependencies()`.
- Charts follow shadcn's chart blocks (area, interactive bar, donut, radial, line, stacked and
  horizontal bar) in `ops/components/ops/charts/`. They do not animate: data refreshes every 5 s
  and a replayed entrance would hide value labels.
- Only the detail sheet reads `?id=` (inside its own Suspense); pages must hydrate with the layout.
- **Assistant** (`/assistant`) is the DM assistant's page: usage and cost from `assistant_turns` through
  `assistant_ops_stats/_list/_detail`, and its settings (model, system prompt, caps, switches) in the one
  `assistant_settings` row the backend reads on every turn; a save applies without a deploy.
- **Recognize a link** (`/recognize`) is the other page that writes: one recognition at a time through the
  backend's public API as its test user (`GET /internal/v1/ops/test-user-token`, behind the dashboard's
  service token), polled until it settles, nothing persisted. It replaced the backend's old test page; the
  backend serves no HTML of its own.
- `STASHH_API_URL` / `INSTAGRAM_API_URL` in `ops/.env.local` point at production on `home-server` or at local dev
  servers; the tokens are the same entries either way.
- **UI is English** (`en-US` formats in `ops/lib/format.ts`, every label in `ops/lib/labels.ts`).
- **shadcn components first.** No raw `ul/li/dl/label/button/img` in `ops/components/ops/`: row
  lists are `ItemGroup`/`Item`, number tiles are `StatGrid` (muted `Item`s), thumbnails are
  `Avatar` (`Thumb`), covers are `AspectRatio`, cards are `Card`, toggles are `Collapsible`, form
  labels are `Label`. Add a missing piece with `npx shadcn add`, never hand-roll it.

## Webhook relay — `hooks.stashh.me`, `/env`

One Meta app, one Instagram account, no test app: Meta's Instagram callback is
`https://hooks.stashh.me/meta/instagram` (Cloudflare Worker, `workers/hooks/`), and it routes
**each sender** to one environment — `prod` for everyone, `dev` (the Mac, `ig-dev.stashh.me` →
`:3002`) for an account that sent `/env dev`, until `/env prod`. Guide and rollout:
[docs/webhook-relay.md](docs/webhook-relay.md).

- **Routing, never mirroring.** An event reaches exactly one environment; do not add a copy path.
- **One shared core:** `instagram/src/webhooks/core/` (environments, commands, WebCrypto HMAC, the
  envelope, the Instagram source). Web APIs and relative `.ts` imports only; the Worker imports it
  by path. Commands and their replies live in `core/commands.ts` only, in English.
- **The envelope** (`x-hooks-relay-*`, sealed with `HOOKS_RELAY_SECRET`) is trusted like Meta's
  signature. No envelope = straight from Meta, still valid (that is the rollback); a broken one = 403.
  Prod is delivered while Meta waits, and what prod cannot take waits in the queue for up to a day
  (Instagram's reply window); dev in the background, then the queue, then the DLQ.
- **Prod and dev share the database.** Every `instagram_messages` row carries its `environment` and
  each worker claims only its own. Outside production only `relay_routed` messages are answered
  (`conversation/outbound.ts`, `META_OUTBOUND`); every outbound path stays inside
  `MessageProcessor.process`, behind `mayMessage`.
- **Never log a body, a sender id or an IP** in the Worker.
- The dev tunnel is a LaunchAgent (`npm run tunnel:install` in `instagram/`), never a terminal or
  agent-session process.

## Backend / API

- **Canonical reference:** the running Scalar UI at `/docs` and the spec at `/openapi.json`.
- **Source of truth:** `backend/src/modules/<domain>/openapi.ts` + `routes.ts` (domains: `places`, `lists`, `library`, `recognitions`, `billing`).
- **"Which endpoints power screen X?"** → [docs/api-screen-map.md](docs/api-screen-map.md).
- **Envelope:** every response is `{ ok, data, meta, error }`. Auth is a Supabase JWT Bearer token on every request.

## Plans and credits

Free and Premium; each has a daily allowance of analyses (rolling 24 h), then an analysis spends one
credit. Only an analysis that finds a place counts. Guide: [docs/api-screen-map.md](docs/api-screen-map.md)
(Plan and credits).

- **The rules live in the database**, not in TypeScript: `create_recognition_task` reserves the
  allowance or a credit under the person's `billing_accounts` row lock; a trigger settles it when the
  task ends (charged / released); `credit_ledger` is append-only and `(user_id, reason, ref)` is unique,
  so every grant and spend happens once. Never count usage or move credits from application code.
- **Settings are one row** (`billing_settings`), edited from ops → Billing; no deploy.
- **One person, one id**: the Supabase user id is the id in Supabase, Mixpanel (`$user_id`) and
  RevenueCat (App User ID, set only after sign-in, never anonymous).
- **Payments (next):** RevenueCat with Paddle on the web, the App Store on iOS, one `premium`
  entitlement. RevenueCat project "Stashh" (`4bee9680`) holds entitlement `premium` and offering
  `default` (`$rc_monthly`, `$rc_annual`); its Paddle web config `app6e836d09cf` is the sandbox
  account (product "Stashh Premium", prices `premium_monthly` / `premium_yearly`). The Paddle API key
  lives only in RevenueCat; never put it in the repo or an env file.
- **iOS sells through the App Store** with the same offering: `RevenueCatShop` behind `PremiumShop`
  (`ios/Stashh/Core/Purchases/`), on only where `RevenueCatAPIKey` is in `ios/Config/<Env>.plist`.
- **A bought Premium has one writer:** `syncFromRevenueCat` re-reads the person's RevenueCat
  subscriptions and writes the plan; `/billing/sync` (web and iOS, after a purchase) and
  `/webhooks/revenuecat` both call it, so neither ever applies a delta. Owner and mock plans are left
  alone. The web sells only where `NEXT_PUBLIC_REVENUECAT_API_KEY` is set (never in production before
  Paddle is live); the backend grants only from `REVENUECAT_ENVIRONMENTS`.
- **The DM assistant reads the plan, never changes it:** `get_plan` (allowance, credits, open tasks,
  next free analysis in minutes) and `premium_link` (a minted sign-in link to the Premium sheet).
  Buying, cancelling and credits stay on the web and in the database. Bought credits never expire (App Store 3.1.1). Following @stashh.me earns nothing
  (Meta's spam standard bans exchanging anything for follows); credit tasks live in the product.
- **Only the backend writes recognition tasks.** People read their own through RLS and nothing else;
  the worker wakes on an empty Realtime broadcast (`recognition-worker`), never on table changes.

## Google place data

A place's Google data is refreshed only when someone looks at it, never by a sweep. Target: the
Places API under $5 a month (plan in `tasks/todo.md`, "Google API under $5 a month").

- **A call bills at its most expensive field.** Text and Nearby Search stay Pro: no `rating`,
  hours, phone or website in their masks (`google-field-masks.test.ts` pins it). `photos` and
  `movedPlaceId` are IDs Only and ride along for free.
- **Monthly limits per Google SKU, never daily budgets** (owner, 2026-12-14). Every call the backend
  sends to Google is counted under its SKU in Google's month (US Pacific, when free usage resets) in
  `google_api_usage`, so the counts read like the bill. Calls made for people (recognition, the place
  screen's live photos) go through `GoogleApiMeter` (`services/google/usage.ts`) and never stop.
  Background work reserves its calls in the database first (`claim_place_refreshes_within_month`,
  `reserve_google_api_calls`) and calls the client with `{ reserved: true }`, so nothing is counted
  twice; at `GOOGLE_MONTHLY_LIMIT_*` (Pro 5000, Enterprise 1000, Photos 1000: Google's free
  allowances) it waits for the 1st, and 0 turns it off. Google Cloud offers only per-day and
  per-minute quotas per method, which would stop recognition too; its monthly budget only alerts.
  Ops → Places shows the months.
- **Two refresh tiers** (`backend/src/modules/places/refresh.ts`), each with its own age:
  - *basics* (Place Details Pro: name, status, category, address, location) for the places a page
    shows — `GET /places`, `/places/nearby`, `/lists/:id/places` — at most
    `PLACE_REFRESH_MAX_PER_RESPONSE` per response;
  - *details* (Enterprise: rating, hours, phone, website) for the place screen (`GET /places/:id`),
    which falls back to basics when details are not due or the month's Enterprise limit is reached.
- **No response waits for Google.** The row is served as stored and the refresh runs behind it; the
  next look shows the fresh values. `claim_place_refreshes_within_month` picks, leases (5 minutes)
  and counts in one statement, so parallel requests never refresh a place twice. A failed call leaves the row and
  the lease runs out; NOT_FOUND sets `google_missing_at` (retried after 30 days); a moved venue keeps
  `google_moved_place_id`.
- **A refresh writes Google-owned columns only** (`mapGooglePlaceToBasicsPatch` / `…DetailsPatch`) and
  never blanks a stored name, address or location Google left out. Stashh's own columns (tips,
  thumbnail, Instagram, menu) are never touched.
- **Photos** (`places/photos.ts`): up to `PLACE_PHOTOS_MAX` (8), the venue's own first (author name
  matches the place name), then Google's order. A photo is fetched from Google the first time it is
  shown and kept in the public `place-photos` bucket (`place_photos`, keyed by a fingerprint of its
  Google Maps link, since photo names expire); after that it is served from storage with no Google
  call. Each refresh brings the kept photos in step with Google's list. Credits (`author_name`,
  `author_uri`) are kept with each photo.
- **A kept photo is a JPEG 1600 px wide at most** (`STORED_PHOTO_WIDTH_PX`), named with its width
  (`<place>/<fingerprint>-1600w.jpg`), with an 800 px copy beside it for Stashh's own photo strip
  (`stripPathOf`): an ask up to 800 px gets the copy, a wider one, iOS (whose strip opens into a zooming
  gallery) and the partner API the full file. Never ask for one photo twice in a row at two widths: until
  it is kept, the second ask is a second billed call.
  Google's JPEG is kept as it came; any other format is re-encoded with `sharp`. `place_photos.width`
  / `height` are the kept file's, read from its bytes, never Google's original. A photo kept 800 px
  wide before 2026-12-14 (named without its width) is fetched again at 1600 by the partner fill,
  under a new name, since the bucket caches a file for 30 days.
- **A partner's places** (`GET /partner/v1/places`, MYD Guides' server, `modules/partner/`) are the
  one exception to "when someone looks": details refresh at `PLACE_PARTNER_DETAILS_STALE_DAYS` (30) in
  the same Enterprise limit, and their photos are kept without a view, within the Photos limit; once it
  is reached the fill (and its photo list) waits for the next month. The
  partner API serves raw place data, the place's tips (`places/tips.ts`: `placeTips`, the same
  cleaning the assistant reads them through) and stored photo URLs: never the posts' words or a live
  Google link. Tips are on `GET /partner/v1/places` only, not on browse (the owner, 2026-12-14). Browsing (`/places/browse`) reads stored rows and never calls Google.
- The DM rating comes from the place row, never from a search answer.

## Recognition evidence

What a reel says about each place it features, kept so a place's tips can be rebuilt from every
reel it appears in (`recognition_transcripts`, `recognition_result_places`, `place_mentions`,
`evidence_jobs`; plan in `tasks/todo.md`, "Place evidence").

- **The transcript belongs to the reel.** Whisper writes it; Gemini finds venues and does not
  transcribe. Never copy a transcript onto a place.
- **A place's evidence is `place_mentions`:** references into the reel's own words (a transcript
  span, a caption range in code points, on-screen text), never text a model wrote.
- **Models that tie parts to places answer with labels** (`S3 → P1`); code turns them into ranges
  and drops a label it did not give.
- Every matched place gets its `places` row at recognition time (`ensureRecognitionPlaces`),
  insert-if-absent: a creation never overwrites a row.
- An analysis is written in one transaction (`save_recognition_result`). Work after the reply
  runs from `evidence_jobs` (`backend/src/modules/recognitions/evidence/`): leased, retried,
  idempotent.
- Stories keep no transcript and no mentions.

## AI safety

Three models read text strangers wrote (the recognition analyzer: posts; attribution: a post's
transcript and caption; the DM assistant: DMs and post tips). The boundary is code after the model, not the prompt — [docs/security/ai-safety.md](docs/security/ai-safety.md).
- An irreversible assistant tool gets a `reply.confirm` action and a real-tap check in code; the
  model never writes `CONFIRM:` / `ERASE_CONFIRM` payloads.
- Text not written by the sender goes through `cleanUntrustedText` (`backend/src/lib/untrusted-text.ts`)
  and reaches the model under a key ending in `_untrusted`; model-written free text that Stashh
  shows is bounded and checked with `findContactTokens`.
- After any prompt or model change: `cd backend && npm run security:redteam`.

## Build / run / test

- **iOS:** build in Xcode. Configs in `ios/Configurations/*.xcconfig`; runtime values (API base URL, Supabase keys) in `ios/Config/*.plist` per environment (Testing/Staging/Production).
  `ios/Config/*.plist` holds real credentials and is **gitignored** — on a fresh clone, copy each `ios/Config/<Env>.plist.example` to `ios/Config/<Env>.plist` and fill in the values before building.
- **iOS CI and TestFlight:** `.github/workflows/ios.yml` runs `StashhTests` on every iOS change. Xcode Cloud archives
  the Production scheme when `develop` changes under `ios/` and gives it to the internal TestFlight group; Apple signs
  it and sets the build number. `ios/ci_scripts/ci_post_clone.sh` writes the config from the workflow's environment
  variables (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`). The build talks to `api.stashh.me`, so an app change that needs
  a new endpoint waits for that endpoint's release.
- **Backend dev:** `cd backend && npm run dev` — API **and** recognition worker (`src/start.ts`) on `:3000`; `src/index.ts` alone starts the API without the worker, so recognitions stay queued. OpenAPI at `localhost:3000/openapi.json`. Models are called through OpenRouter (`OPENROUTER_API_KEY`). `npm start` runs the compiled `dist/` (`npm run build` first), which is what the image does.
- **Production:** containers from the root `compose.yaml` — `docker compose up -d --build --wait` on any Docker host with `deploy/*.env` filled in. `home-server`, the Mac mini on the home LAN (`ssh home-server`), follows `master`: a release merged there is live within about a minute (`deploy/update.sh` every minute from a LaunchDaemon; Docker runs in a Lima VM). Runbook: [docs/deploy.md](docs/deploy.md). Nothing runs in production on the development Mac.
- **Web dev:** `cd web && npm run dev` → `localhost:3001`. The backend owns `:3000`, so the web app is pinned to `:3001` in `package.json` and `.claude/launch.json`. `npm run build` / `npm run typecheck` before calling web work done.
- **Hooks relay:** `cd workers/hooks && npm run hooks:typecheck && npm run hooks:test`; `npm run hooks:dev` runs it locally on `:8787`. The Worker `stashh-hooks` deploys itself from `develop` (Cloudflare Workers Builds; docs/webhook-relay.md).
- **Ports are fixed, in every session:** backend `3000`, web `3001`, instagram `3002`, ops `3003` (127.0.0.1 only), hooks relay `8787` (local only). Never start a service on another port and never add an alternate-port entry to `.claude/launch.json`: the dev chain is wired to these numbers (`ig-dev.stashh.me` → `127.0.0.1:3002` → backend at `localhost:3000`), and a backend on 3010 is invisible to it. If the port is taken by the same service, reuse it; if by something else, stop and ask.
- **`/env dev` (Meta → hooks relay → this Mac):** the `stashh-dev` tunnel runs as a LaunchAgent (`npm run tunnel:install` / `tunnel:status` in `instagram/`), independent of any session. Routing an account here works whenever `instagram` runs on `:3002` (`npm run dev`, `HOOKS_RELAY_SECRET` in `instagram/.env`) and, for recognitions, `backend` on `:3000`. Started from an agent session it dies with the session — start them in your own terminal. Guide: [docs/webhook-relay.md](docs/webhook-relay.md).
- **iOS unit tests:** `ios/StashhTests/` (Swift Testing, scheme Staging): opening hours, filters and search, the library store, pins. No network.
- **Integration tests:** `ios/StashhAPITests/` (Swift Testing, `.serialized`). They hit the **real backend** — never mock the API in these. Run a local backend first.

## Conventions

- Branches: `develop` (integration), `master` (releases: `home-server` deploys it, Vercel serves stashh.me from it). Production gets a change through a `develop` → `master` release PR. Match commit style from `git log`.
- Small, root-cause changes — no drive-by refactors, no backwards-compat shims, no speculative abstractions.
- Never commit secrets (`.env*`, plists with real keys).
- Don't reimplement what the platform or the existing abstraction already gives you — extend the chain, theme the native control.
