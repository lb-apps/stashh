# Lessons

Patterns extracted from user corrections. Reviewed at session start.

## 2026-08-25 — Don't install a second component library to satisfy a tooling mention

**Correction:** "shadcn yanlış, heroui library kullanacağız."

**What happened:** The request named both shadcn and HeroUI. I treated "install shadcn"
as a hard requirement, discovered the two libraries are architecturally incompatible
(shadcn = Radix + CVA, HeroUI v3 = React Aria + tailwind-variants), and invented a
blended ruling: HeroUI for tokens, shadcn CLI kept around for "gap-filling". The user
wanted one library.

**Why it was wrong:** When a request names two overlapping tools and one is explicitly
made the source of truth for tokens *and* component base, that clause is the decision —
the other name is context, not a second requirement. Layering both in "just in case" is
speculative architecture, exactly what this repo's CLAUDE.md forbids ("no speculative
abstractions"). It also doubles the dependency surface for zero delivered value.

**How to apply:** When two libraries in one request cannot coexist cleanly, stop and ask
which one wins *before* installing either. Do not resolve the conflict by adopting both.
Prefer one library end-to-end; a component the library lacks gets hand-written against
that library's tokens.

**Cost of the miss:** low — caught before `shadcn init` ran, so no dependencies or
`components.json` landed. Only the plan file needed rewriting.

## 2026-10-14 — Don't add test infrastructure the owner's setup doesn't need

**Correction:** "test diye ayrı bir şeye gerek yok bu proje için" / "app'i kullanacak hesap da sadece bu".

**What happened:** For the Instagram DM channel I planned a second Instagram account as an
Instagram Tester and recommended separate dev and prod Meta apps — the generic "safe" setup
from Meta's docs.

**Why it was wrong:** The app serves exactly one account the owner controls, and the owner
tests by messaging it from a personal account. A tester account and a second app add setup,
secrets and drift for no gain. The one role Meta actually requires (the serving account as
Instagram Tester, to generate its token) is not a test setup.

**How to apply:** Before proposing staging/test duplicates (accounts, apps, projects), check
who the system serves and how the owner already tests. Default to the single real setup and
add duplicates only when a concrete risk demands it — and name that risk.

## 2026-10-14 — Untracking a file: back it up before switching branches

**What happened:** `.claude/settings.local.json` was untracked (`git rm --cached`) on a feature
branch while `develop` still tracked it. After the PR merged, `git checkout develop` overwrote the
now-ignored local file with develop's committed copy (git replaces ignored files without asking),
and the fast-forward pull that brought in the deletion removed it from disk. The owner's
uncommitted permissions and MCP server approvals were lost; only the committed version survived.

**How to apply:** When a change untracks a file that must keep living on disk, copy it to the
scratchpad before any checkout, pull or merge, and restore it afterwards. Check the file still
exists after switching branches before reporting the switch as done.

## 2026-10-14 — Design source for new surfaces
- **Mistake:** built the ops dashboard's palette and design language from `web/lib/discovery/tokens`, but the current Stashh design lives in a Claude Design project ("Stashh - stack lists", claude.ai/design/p/16d56bb0-…).
- **Rule:** before styling a new surface, confirm with the user which design source is current; repo tokens can lag the design project. If the project link can't be opened (no claude.ai session in the browser pane, no `/design-login`), ask for access before styling, not after.

## 2026-10-14 — Tailwind v4 focus outlines
- **Mistake:** `focus-visible:outline-3` on elements whose base has `outline-none` rendered no
  ring — v4's `outline-none` sets `--tw-outline-style: none`, which the width utility inherits.
- **Rule:** pair it with `focus-visible:outline-solid`, and check focus with the keyboard
  (computed `outline-style`), not by reading class names.

## 2026-10-14 — Custom Tailwind scales and class merging
- **Mistake:** added `text-display` / `rounded-card`; the shadcn `cn` (tailwind-merge
  semantics) treated `text-display` as a colour and dropped it beside `text-foreground`.
- **Rule:** when adding a theme scale, extend `cn`'s config (`createCn({ extend })`) in the same
  change and test a merge of the new class against its neighbours.

## 2026-10-14 — "Slowness" is the user's symptom, not a list of every delay
- **Mistake:** asked about HomeKit lights feeling slow, I counted the lights' deliberate 1 s fade
  (`transition: 1`) as part of the problem and removed it once the user said "do both". The user
  meant system latency (command → light starts reacting); the fade was a chosen look.
- **Rule:** separate configured behaviour (fades, delays, schedules) from faults before offering
  fixes, and say which bucket each finding is in. Only offer to change a deliberate setting as an
  explicit, separately named option — never bundle it with fault fixes.

## 2026-10-14 — Following a kit vs. what the owner already approved
- **Mistake:** copied the console kit's docked run panel, replacing the detail dialog the owner
  had already approved; they wanted the dialog back.
- **Rule:** a design-kit pass restyles; it does not change an approved interaction (dialog vs
  docked, page vs sheet) without asking. List such behaviour changes in the plan as a question.

## 2026-10-14 — "Light only" must be enforced, not assumed
- **Mistake:** the ops console was declared light-only, but Tailwind v4's `dark:` follows
  `prefers-color-scheme` by default. On the owner's dark-mode Mac every shadcn `dark:` class
  applied (search field at 30% opacity), so greys on greys lost contrast. Testing in a light
  browser profile hid it.
- **Rule:** in a light-only app, pin `@custom-variant dark` to an unused class on day one; audit
  contrast with the computed background behind each text node, and test with the OS in dark mode.

## 2026-10-15 — Don't design around the owner's language

**Correction:** "bu sistem her dilde doğru çalışmalı. Sadece Türkçede değil."

**What happened:** The recognition plan proposed "Turkish-aware" name normalisation (İ→i, ı→i,
token Dice) and used only Turkish examples, because every recent DM share was Turkish.

**Why it was wrong:** The sample was local; the product is not. The stored results already held
a Greek post from Athens and an English one from Manchester. Code that normalises for one
language silently degrades every other script, and a plan with one-language examples invites
one-language tests.

**How to apply:** For anything that touches content (matching, parsing, prompts, tests), start
from "any language, any script, any country": Unicode-level normalisation, model-judged
meaning instead of word lists, no region bias, test cases from at least three scripts. Treat
the UI/reply language as a separate, explicit product decision and ask about it rather than
inheriting the owner's language.

## 2026-10-15 — Merge the PR yourself

**Correction:** "prları merge edebiliyor olmalısın, bunun için izinleri vs düzenle."

**What happened:** Two features in a row ended with "merge the PR, then I'll continue", because
the auto-mode classifier had once denied `gh pr merge` and I treated that as the owner's
decision rather than a permission to arrange.

**Why it was wrong:** The owner wants the whole loop closed — branch, PR, green CI, merge,
deploy, cleanup — without a manual step in the middle. A denied tool call is a permission
question to resolve with them, not a boundary to design the workflow around.

**How to apply:** `.claude/settings.local.json` allows `gh pr merge`; merge once CI is green
(`--merge`, as the repo's history does), then bring the checkout back to `develop`, delete the
branch locally and on origin, and confirm whatever auto-deploys is tracking the merged branch
before the branch disappears. When the classifier denies a follow-up under the same label, use
plain single commands (`git checkout develop`, then `git pull --ff-only`) — never widen the
allow list just to get past a denial.

## 2026-11-01 — Replacing a catch-all ingress took Instagram DMs down

**What happened:** To add `api.stashh.me`, the tunnel moved from `--url http://instagram:3002`
(every hostname → instagram) to an ingress file that named only `instagram.stashh.me`. Meta's
callback was really `https://ig-dev.stashh.me/webhooks/instagram`, a hostname that had been
repointed at the prod tunnel and only worked because of the catch-all. After the deploy Meta got
404s, and DMs went unanswered until a hotfix (#18) put the `ig-dev` rule back.

**Why it was wrong:** I checked the hostnames I knew (docs said `instagram.stashh.me`) instead of
the ones actually routed: the DNS records pointing at the tunnel and the callback Meta has stored.

**How to apply:** Before narrowing any routing (tunnel ingress, proxy, DNS), list what really
uses it — every DNS name CNAMEd to the tunnel, and every external caller's configured URL (Meta
callback, OAuth redirects) — and keep a rule for each, or move the caller first. After the deploy,
watch real traffic (`instagram_messages` rows, container logs), not only `/health`.

## 2026-11-04 — A Cloudflare dashboard edit can roll a Worker back to a stale version

**What happened:** The two hooks-relay secrets were added one after the other on the
stashh-hooks Settings page. The second save was made from a page that had not reloaded
after the first, and Cloudflare built the new version from the old one. It dropped
`HOOKS_RELAY_SECRET` and every binding the Git build had set (`DEFAULT_ENV`, `PROD_URL`,
`DEV_URL`, KV, queue). The Worker would have refused or misrouted every delivery.

**How to apply:** After any dashboard change to a Git-built Worker, read the live
version's bindings back (Settings, or `/workers/scripts/<name>/settings`) before moving
on. Reload the page between two saves. If bindings are lost, *Retry build* restores the
config from `wrangler.jsonc`; secrets survive a `wrangler deploy`.

## 2026-11-04 — A hostname the relay probes must not still be served by production

**What happened:** While `ig-dev.stashh.me` still reached production (its old ingress
rule), the owner sent `/env dev`. The relay's probe got 204 from production, so "dev" was
production for a few minutes. Nothing broke, but the routing was not what it said.

**How to apply:** Until a dev hostname really points at the dev machine, `/env dev` is
not a test. Move the hostname first (DNS to the dev tunnel), confirm the probe is
answered by the dev instance (its log says `environment: "dev"`), then test.

## 2026-11-04 — Say "install the app on the org", not "connect GitHub"

**Correction:** "yeni bir github hesabi neden? emirerdo'nun sahibi oldugu Little Big Apps
organization altinda zaten proje."

**How to apply:** For Workers Builds or any GitHub App, name exactly what happens: the
owner installs the provider's GitHub App on the existing `lb-apps` org, only for the one
repo. Never word it as a new account or a new connection.

## 2026-11-04 — Rows written in one statement share a timestamp

**What happened:** The DM assistant answered one message late ("Naber" got the answer to the previous
question). Each turn's user and assistant rows were inserted in one statement, so they had the same
`created_at`; the history sort broke the tie by random id and often filed the answer before its
question. Hours went into prompt rules ("never repeat yourself") and message reordering before a
dump of the actual request showed the pairing.

**How to apply:** When ordering matters across rows written together, give them explicit, distinct
timestamps (or a sequence) and a deterministic tiebreak. And when a model misbehaves in a way a
prompt rule does not fix, dump the exact request it receives before touching the prompt again.

## 2026-11-04 — The owner's bar for the assistant's language

**Corrections:** "süzebilir gibi İngilizceden direkt çeviriler olmamalı" · "hazır cevaplar olmasa daha iyi
(kullanıcıya opsiyon olarak sunulan)" · "agent daha net, Gen-Z ile arkadaş olabilecek bir tonda, emojileri
yerli kullanan".

**Rules:** No dictionary translations of English product words; the loanwords locals use
("filtrele", "link", "post", "Reel"). No next-step quick-reply chips under answers; people write what they
want (the feature stays behind `ASSISTANT_SUGGESTED_REPLIES` / `RECOGNITION_SUGGESTED_REPLIES`, off).
A friend's register with emoji where they add meaning. Small talk is answered as small talk, never with
the product pitch. Verbatim samples in the prompt get copied: keep them few and mark their language.

## 2026-11-06 — Product analytics live in the interfaces people use

**Correction:** "bu eventler worker tarafi icin degil, sadece insanlarin gordugu ve kullandigi
arayuzler icin olmali" — the first Mixpanel plan put events in the backend services, the recognition
worker and the Instagram DM service.

**How to apply:** Mixpanel events are fired from the UI a person sees and touches (web today, iOS
when it resumes). Backend, worker, DM service and ops carry no Mixpanel code; their numbers stay in
the ops SQL functions. A state change is tracked in the client when the server confirms it (the
mutation's `onSuccess`), so one action is one event.

**2026-11-12, the owner widened it:** "analiz eventleri de çok önemli". The Instagram DM conversation
is an interface people use too, so the DM service sends what the person lives there (sign-up, a share
taken in, its answer), once the message has settled. The point of the rule stands: no event describes
how the system worked. Backend, worker, relay and ops still send none.

## 2026-11-08 — UI previews run in the Instagram in-app browser simulator

**Correction:** "UI calisirken hep instagram in app browser simulator'de calisacagiz" — I opened a
bare 375pt viewport, while the simulator built in an earlier session sat uncommitted in the
`ui-changes` worktree.

**How to apply:** Web UI work opens at `/app/dev/iab`, as CLAUDE.md now says. When the owner refers
to something built before and `develop` has no trace of it, check `git worktree list` and past
session transcripts before concluding it does not exist.

## 2026-11-08 — Never drive the owner's default browser

**Correction:** "hicbir zaman default browser yani arc'i kullanmamali Claude benim hesabimda" — I used
claude-in-chrome to read claude.ai/design and kept retrying it after it timed out. The tool reports only
"Browser 1, macOS", so being listed as the preferred browser says nothing about which browser it really is.

**How to apply:** no `mcp__claude-in-chrome__*` and nothing that opens the default browser (`open <url>`,
CLI logins). claude.ai goes through the built-in pane after the owner signs in there, or through files
they download.

## 2026-11-13 — A carousel is one post, not a list of one venue per slide

**Correction:** "illa kaydırmalı diye her slide'da bir mekan olmak zorunda değil; slaytların
içeriklerini de okumalı ve genel paylaşımı analiz etmeli."

**What happened:** Working on the carousel bug I framed the failure as "a list post read from one
slide", the same framing the old `names_elsewhere` rule and carousel instruction had. The owner's
own failing post was one venue spread across slides, named nowhere on the shared page.

**How to apply:** When a bug report names a content format (carousel, Reel, story), do not infer
its structure from the most common example. List the shapes it takes (one subject across slides,
one per slide, mixed) and check the fix and the eval set against each; ask for the reporter's own
failing example early and test with it.

## Stashh Ads Manager lives in the Little Big Apps Chrome profile (2026-11-18)

**Mistake:** Opened Ads Manager with `Control_Chrome open_url`, which landed in the only open
window, the My Dora profile. Every page read then failed with "Google Chrome is not running"
(the same failure behind the empty daily ad reports since 14 Nov). Owner: "yanlış chrome
penceresi, Little Big Apps ile giriş yap".

**How to apply:** For Stashh's Meta account, open the URL in the Little Big Apps profile first:
`"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --profile-directory="Profile 1" "<url>"`
(Default = My Dora). Then drive that window by id with `osascript` (`set index of window id … to 1`,
`execute tab id … javascript`). Never read Stashh ads from the My Dora window.

## 2026-11-20 — A usage report counts real users doing the core action, and is checked twice

**Correction:** "eksik bilgiler var… verilerin de doğru olduğundan emin ol… esas KPI: bir kullanıcı
ortalama kaç günde bir reel analizi başlatıyor, rastgele mesajları sayma."

**What happened:** The first infographic counted every row: team/test accounts (199 analyses, incl.
ops-panel `bypass_cache` runs), and Stashh's own ad post that 298 analyses were of. That inflated
places per analysis (0.90 → 0.77, 0.61 without the ad) and İstanbul/coffee shares, and "return
frequency" mixed chat messages with analyses.

**How to apply:** Before any product-metrics report: (1) exclude team/test accounts (created before
the 2026-10-26 launch) and ops test runs; (2) look for one piece of content analysed by many users —
it is our own promo, report with and without it; (3) define the KPI on the core action
(`recognition_tasks`), with Istanbul day boundaries; (4) verify with server-side counts
(`Prefer: count=exact`) and an independent recomputation before presenting.

## 2026-11-20 — A report HTML must show its charts without JavaScript

**Correction:** "eksik görünüyor html… grafikler vs yok."

**What happened:** The charts were SVG drawn by a script after load. The owner's viewer does not run
scripts, so every chart area was empty; my headless checks ran with scripts on and missed it.

**How to apply:** Build report charts as static HTML/CSS (bars as positioned divs, tooltips as
`title`), generated from the metrics file rather than typed in. Script only for extras (keyboard
nav). Before sending, render a copy with every `<script>` stripped and look at it.

## 2026-11-20 — Product reports speak in standard product metrics

**Correction:** "başlıkların ve yazıların kafa karıştırıcı… senior product manager'sın, doğru terimleri
kullan: day 0, day 7 retention gibi."

**How to apply:** Frame usage reports with the standard set and define each once on a glossary
slide: Day 0, active user (core action), activation, aha moment, classic Dn retention (active on
exactly day N, only users who completed day N) and unbounded Dn+ return, cohort table by signup
week, DAU/WAU and stickiness, core-KPI frequency. Headlines state the metric and its value. In a
`lang="tr"` page, uppercase English labels in code per word, never with CSS `text-transform`
("SİGNUPS").

## Never source an env file to read one secret (2026-11-25)

**What happened:** to send a test webhook I ran `set -a; . ./backend/.env; set +a`. One value was
`Bearer <hex>`; the shell split it at the space, ran the hex as a command, and the "command not found"
error printed the secret into the transcript. It had to be rotated.

**Why:** a shell is not a dotenv parser. Unquoted values with spaces, `#`, `$` or quotes break, and the
breakage is printed — with the value in it.

**How to apply:** read a single key with `grep '^KEY=' file | cut -d= -f2-` into a variable and pass it
on; never source a whole env file. Generate secrets without spaces (`openssl rand -hex 32`). Print only
lengths, prefixes or status codes.

## 2026-11-26 — "Haftalık" means one weekly-average distribution, not a table of weeks

**Correction:** "bana haftaları yazma, haftalık şeklinde istiyorum … tüm zamanlar."

**How to apply:** When the owner asks how often people use the product "haftalık" (or "günlük"),
compute each user's own all-time average per week (analyses and active days, from signup to today,
a user younger than a week counted as one week) and show one distribution across all users with
the zero bucket included. Do not break it down by calendar weeks unless asked; say how many recent
sign-ups sit in each bucket, since the one-week floor pushes them upward.

## 2026-11-27 — Web navigation is iOS 27's: a step down the hierarchy pushes

**Correction:** "navigasyon sistemini Apple iOS 27 ile bire bir aynı yapalım demiştik, sende push
navigasyon yok sanırım. Listeye tıklandığı zaman push etmeli o sayfaya."

**What happened:** I built the district page as one more page sheet, like every other screen on
`/app`, without asking whether it was a drill-down or a task.

**How to apply:** Before adding a screen to `/app`, decide its kind the way UIKit/SwiftUI does: a
step down the hierarchy (My places, a list, a neighbourhood) is a `PushRoute` on the page's
`NavigationStack` (slides in from the right, back button, edge swipe); a self-contained task (a place,
filter, profile, premium, new list, list picker) is a `SheetRoute` presented as a `PageSheet`. The
route's kind lives in `shell/sheet-state.tsx`; call sites only `open()`. Check motion in a browser
that runs animation frames: the app's hidden Browser pane runs none.

## 2026-11-27 — A sheet follows the gesture; it never moves on its own

**Correction:** "içinde kaydırmaya başladığım an kendisi yükselmeye başlıyor veya alçalıyor, halbuki
apple'daki gibi interaktif olmalı … gerekli olduğu zamanlarda yükselmeli ve alçalmalı."

**What happened:** The first `DetentSheet` turned any wheel stroke into an animated jump to the next detent,
and a mouse drag that left the sheet was lost.

**How to apply:** A sheet over content is UIKit's: a scroll raises the sheet under the finger or trackpad
until `full`, and the same gesture then scrolls the content; down, the content returns to its top first and
only then the sheet follows. Settle only on release (finger: projected velocity; trackpad: by position,
because its momentum already arrived as wheel events). Follow a pointer gesture on `window` from press to
release, keep a slop so taps stay taps, and test with incremental moves, not one jump. Latch a wheel gesture
to where it started (a window capture listener, ~140 ms idle ends it): a sheet that moves out from under the
cursor must not hand the rest of its scroll to the map, and a map gesture drifting over the sheet stays the
map's.

## 2026-11-29 — Type is chosen by role, not by the nearest token

**Correction:** "genel olarak sitedeki yazı size'larında dengesizlikler var gibi /apple-design ile çöz hepsini"

**What happened:** Every screen used Discovery tokens, yet the same role was drawn with different ones: four
sheet-title looks, home's 22 heavy section title beside My places' 13 uppercase label, list rows at 17 and 24,
a 13 uppercase distance next to a 15 rounded rating, ratings at black weight under bold titles, line-heights
borrowed from other sizes or missing.

**How to apply:** Before styling text on `/app`, find its role and copy the existing one (`tasks/todo.md`,
District page, Round 6):
- A section of content takes a title (`ContentSection`); a form's group or a field takes a micro label (`Section`).
- A title carries the weight; metadata is never heavier than the title it sits under (rating bold, counts,
  distance and price semibold, all 15 rounded on one line).
- Every `--fs-*` goes with its own `--lh-*`; tracking follows size (display ≥ 34, title 22–30, tight below).
- Measure computed styles per screen before calling type work done, not just the source.

## 2026-11-29 — A sheet with a "Show N" button applies from that button

**Correction:** "chiplere tıklandığında açılan sheet'de seçim yapılınca otomatik apply etme filtreyi, sheet'deki cta ile yap."

**What happened:** The category page's filter sheets applied every choice live to the page behind, while their
primary button only closed the sheet — two ways to commit one decision, and a dismissed sheet still kept its changes.

**How to apply:** A sheet with a primary action button commits only through that button. Its choices are a draft
(held by the page, seeded from the applied state each time the sheet opens); the button counts and applies the
draft; Clear clears the draft; scrim, drag, Escape and close drop it. Live apply belongs only where there is no
commit button at all.

## 2026-12-05 — Chrome: prove the profile before every tab, not once per session

**Correction:** "her zaman yanlis chrome profilinde aciyorsun sekmeleri"

**What happened:** `select_browser` picked Browser 1 (Little Big Apps), but between turns the session fell back
to Browser 2 (My Dora) without a word, so `tabs_context_mcp` / `tabs_create_mcp` opened windows and tabs in My
Dora. The device id was trusted instead of checked.

**How to apply:** Before any Claude in Chrome action for Stashh, in the same turn:
- `list_connected_browsers`; if the one `inUse` is not the Little Big Apps profile, `select_browser` it.
- Prove it: open `myaccount.google.com` in a new tab and read the account button — `info.littlebigapps@gmail.com`
  is right, a `mydorahotel.com` address is wrong. Device ids and "Browser N" names change; never go by them.
- Repeat the check at the start of every later turn that touches Chrome (the selection does not persist).
- If a tab was opened in the wrong profile, close it (never the last tab of a window) and say so.

## 2026-12-30 — iOS neutrals are the system's, not the web's

**Correction:** "grilerimizin tonlari fazla sicak, patlak guzel renklerimize uymuyor ki zaten bence system
renkleri kullanilmali bgler icin"

**What happened:** The iOS port copied the web's warm bone and greys value for value. Next to the bright cobalt
and category colours they read as yellowed, and they set the app apart from the system chrome around it.

**How to apply:** On iOS backgrounds, greys, text and fills come from `UIColor`'s semantic colours, through
`AppColor` (`surfacePage`, `surfaceCard`, `surfaceSunken`, `fill`, `fillStrong`, `text…`); shadows are untinted.
Only brand and category colours are Stashh's own hex values. A token shared with the web is a starting point:
where the system has its own answer, take the system's.

## 2026-12-30 — iOS uses Apple's icons, font and glass

**Correction:** "tum filtre chipleri de glass olsun apple'in. 2d olan ikonlarin hepsi sf symbols olacak" and
"apple'in kendi systm fontu kulanilacak"

**What happened:** The iOS port carried the web's stand-ins over: Lucide SVGs for the categories, white filled
chips, rounded numerals. Those exist on the web because it cannot use Apple's; on iOS the originals are there.

**How to apply:** On iOS take the system's part first: SF Symbols for every 2D icon (the nearest symbol when there
is no exact one), San Francisco in its default design, glass button styles for floating controls and chips.

## 2026-12-30 — iOS: native controls everywhere, and motion that follows the finger

**Correction:** "buttonlarda da ios native glass buttonlari kullan … sadece bizim design taste'imizin gerektigi
yerlerde custom componentler"; "semtler section'daki haritanin oldugu kartlarda harita cok silik"; "arama
sonuclarinda kac mekan vs ciktigi bilgisini verme"; "acilan fotograf galerilerinden interaktif sekilde cikabiliyor
olmam lazim"; "haritada sectigim yeri merkeze animasyonla alip oraya biraz zoom yapmaliydi"

**What happened:** Buttons and cards were hand-drawn where iOS has its own; the map tiles lay under a white wash so
the name could sit on them; search counted its results; the system zoom's own dismissal was trusted without trying
drags that are not straight down; the map only nudged a tapped pin out of the sheet's way.

**How to apply:**
- Glass button styles, `GroupBox`, `Form` and `ContentUnavailableView` first. Custom only for Stashh's own cards,
  pins and stickers.
- Never fade a picture to put text on it: the text goes under it.
- Search shows results, not how many there are.
- Whatever opened with a gesture closes with one. Try it with real, slanted drags and look at the recording.
- Selecting something moves the camera to it: centred in the part of the screen that is free, closer than before.
- Test data looks like production: every place has a photo.
- A sheet that can change what it shows while it is up needs `.id(…)` on what it shows: SwiftUI keeps the old
  `@State`. Tapping a second pin showed the first place's photos, and would have saved its note.
- Try the second thing too: another pin with a card open, back from full height, Reduce Motion.

## 2026-12-30 — iOS: look for what was already agreed, and do not ship a flat screen

**Correction:** "hicbir yerde 17 mekan 12 kategori gibi ifadeler olmasin"; "semtlerin altindaki harita tasarimi
yanlis, biz bunu degistirmistik"; "ya mapbox kullanmayacaksin appde her zaman apple maps"; "text dikeyde ortali
degil"; "filtre sheet'inin tasarimi … zayif ve cok duz"; "cemberler pek visually tastey degil"; "metre degil de
belki … 3dk"; "kategorilerin sayfalarinda … banner"; "arama yaparken sonuclarin gelislerinde de native animasyon"

**What happened:** One count was removed from search after the last correction and the rest were left. The
neighbourhood map was designed again though a version had been agreed in another session, and when that was found,
its vendor was copied along with its look. A default `Form`, a plain page title and thin blue circles were taken as
done because they worked. A line-height multiple pushed every button's letters 1 pt down.

**How to apply:**
- A correction names one case of a rule. Look for the rule's other cases in the same round.
- Before designing a part that exists on the web or the landing, find the agreed version. Copy the look, not the
  vendor behind it: on iOS the platform's own service comes first.
- Compare a new screen with the best one in the app. A bare form or a bare title is a draft.
- Give the measure people think in: minutes on foot, not metres.
- Single-line control text keeps the font's own line height; check centring in pixels.

## 2026-12-30 — iOS: the plain system presentation first, and say where a number belongs

**Correction:** "ana sayfadan mekana basinca normal alttan acilmali ya sheetler mekanlar icin"; "apple native present
modal sheet"; "bu hava durumu sadece hava durumu gosteriyor … haritanin neresinde isem oranin adini da gostermeli"

**What happened:** A place's sheet grew out of its card, which felt less native than the sheet everybody knows. The
weather showed a temperature without saying of where, on a map that can be moved anywhere.

**How to apply:**
- A sheet slides up from the bottom. A zoom transition is for a push that grows into a page.
- A value on a map names the place it is about, and follows the map.
- Look at the status bar on every screen with a coloured top, entered from each tab, before and after scrolling.
- When a system modifier seems to be ignored, measure the variants side by side before guessing a cause.

## 2026-12-30 — iOS: when the system has the behaviour, use the system's, even from UIKit

**Correction:** "zoom in out yaparken mekanlarin birlesip tek top olmasi … neden glitvhy ve animasyonu bozuk? Apple
native olarak bu zoelligi veriyprdu"

**What happened:** SwiftUI's `Map` has no clustering, so I wrote one. It ran only when the map came to rest, and pins
popped. UIKit's `MKMapView` has had it, animated, for years.

**How to apply:**
- "SwiftUI has no API for it" is not "Apple has none". Look in UIKit before writing a system behaviour by hand.
- Record a gesture while it happens. Screenshots before and after hide what goes wrong in between.
- After moving a view to UIKit, read the accessibility tree again: MapKit named every pin "Map pin".

## 2026-12-31 — A step the owner has to do on their phone is checked before it is written down

**Correction:** "hayir??" (long-pressing "Haritanda aç" offers no copy); "dur haritanda ac dedigi zaman app yukluyse
direkt app'i acsin iste olmaz mi"

**What happened:** The app's sign-in rested on copying the DM's link. Instagram gives a button's link no copy, so
nobody could have signed in. I had taken "Instagram never opens the app" as final, but a custom URL scheme does.

**How to apply:**
- Instructions about someone else's app are a claim. Test them, or say they are untested.
- When a platform blocks the direct way (universal links), try its other ways on a real device before designing
  around it.
- Data missing on a Vercel preview is CORS first: the API answers `stashh.me` only.

## 2026-12-31 — iOS: do not switch off what the system does by default

**Correction:** "ben asagi kaydirrirken apple maps interaktif sheet'i uzatiyor bizde neden oyle olmuyor? Native cozumler
isityorum"

**What happened:** The place sheet had `.presentationContentInteraction(.scrolls)`, which turns off the resize that every
sheet with two heights has. Nothing explained why.

**How to apply:**
- A modifier that opts out of a system behaviour needs a reason written beside it. Without one, delete it.
- Check a sheet by dragging its content, not only its handle.

## 2026-12-31 — iOS: the default URLSession writes tokens to disk

**What happened:** An audit of the caches found Supabase's sign-in answer, refresh token included, in the app's
`Cache.db`. The session itself was in the Keychain; the copy came from `URLSession.shared`, which the SDK and our own
`APIClient` used.

**How to apply:**
- Anything that carries a person's data goes through `URLSession.uncached`. An SDK that takes a session gets that one.
- After adding an SDK, look into `Library/Caches/**/Cache.db` in the simulator for what it left there.

## 2026-12-31 — iOS: names on the map, and areas that are still loading

**Correction:** "haritadaki toplarin yanindaki mekan isimleri max 1 satir olsun ve genislikleri belli olsun max" and
"fotografi yuklenmekte olan alanlarda kategorinin rengi ve ikonunu kullanma, grinin bir tonu olsun yeter"

**How to apply:**
- Text laid over a map gets one line and a fixed largest width, with "…".
- A photo on its way is a plain grey. The category's colour and icon stand in only where there is no photo at all.

## 2027-01-01 — iOS: what moves together is one movement

**Correction:** "haritada mekana tiklamak ve mekandayken bos yere tiklama, harita ve sheet animasyonlari ayni hizda ve
surede senkron olmali", and "Apple boyle bir app yapsa nasil olurdu sorusunun cevabini veriyoruz"

**How to apply:**
- Measure the system's animation (a display link on the presentation layer) and run ours on the same spring, started
  by the same event. A curve that merely looks close drifts apart.
- A list grouped by a field that Google may leave out drops places silently. Check the data by country, not with
  İstanbul alone.
- Install each new build on the simulator the owner is watching, not only on the one used for tests.
- An empty state goes where the framework's page puts it (`.overlay` on the scrolling container) and is looked at with
  the keyboard up, with and without bars. "Klavye search bar gibi seyler safe areayi degistiriyor ama seninki
  mumkun olan alanda kendisini ortalamiyor."

## 2027-01-01 — iOS: a picture of a thing shows the thing

**Correction:** "listeler icin yapilan thumbnail, listenin icindeki ilk 3 mekanin thumbnail'indan olusmali ama sanki
eksik sende"

**How to apply:**
- A cover with room for three shows three real photos; blank cards stand only for places that are not there.
- Large text is looked at, not assumed: a one-line limit that is right at the normal size cuts every name at the largest.

## 2027-01-01 — iOS: a design remark is about the screen it was made on

**Correction:** "hayir profil sayfasi icin dememistim ya onu geri al", "ben sadece ana sayfa icin demistim", then
"yakinimda dedigimiz kartlar cok guzel havada duruyordu onu geri getir", and "bu context menudeki ikonlar renkli
olmasin, monochrom standart; kendin sola checkmark ekleme"

**How to apply:**
- Change the screen the owner is looking at, and nothing else. Name the other screens it could apply to; do not touch
  them.
- When the remark does not match what is on the screen (home's sections had no background of their own), say so and ask,
  before changing something that only comes near it.
- Inset grouped boxes on profile and the floating white cards of "Near you" are liked: they stay.
- Colour in a symbol belongs to chips and pins. In a menu the system decides, tick included.
