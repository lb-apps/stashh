# Premium paywall — research brief (December 2026)

Why the web Premium sheet looks the way it does, the five variants built from this research, and the one
recommended to ship. Researched 2026-12-08. Full notes (54 benchmark findings, the regulation reading, 16
Mobbin teardowns) were kept outside the repo; this is the short version.

Product in scope: Premium at ₺129,99 / $3.99 a month or ₺999,99 / $29.99 a year, auto-renewing, **no trial**,
sold on the web through RevenueCat Web Billing with Paddle as merchant of record. Most visitors reach it from an
Instagram DM link, inside Instagram's in-app browser.

Evidence labels: **[large]** = a vendor report over thousands of apps; **[case]** = one vendor case study, no
sample size; **[rule]** = a guideline or law.

## What the evidence says

### Layout

- **Two plans, annual pre-selected.** Two-plan paywalls are the most common shape (41–60% by category); 67% of a
  100-paywall sample pre-selects annual, and buyers keep whatever is pre-selected. **[large]**
  RevenueCat *State of Subscription Apps 2026* — https://www.revenuecat.com/state-of-subscription-apps-2026/ ·
  Adapty *State of Paywalls 2026* — https://adapty.io/state-of-paywalls/report/
- **Plan count and duration are worth testing; visuals and copy matter less.** Average LTV uplift of winning tests:
  plan duration 58.7%, plan count 57.1%, price 45.5%, visual/text 34.6%. **[large]**
  Adapty, 2026-03-13 — https://adapty.io/blog/mobile-app-monetization-2026/
- **Short and single-screen wins.** A stripped-down paywall beat a detailed comparison chart by 111%; a single page
  beat a multi-page flow by 16%. **[case]**
  https://superwall.com/blog/the-paywall-tactics-behind-usd100k-month-apps ·
  https://superwall.com/case-studies/stompers.md
- **An annual plan beside the monthly anchors it.** Adding annual at 60% of 12× monthly raised proceeds per user
  80%. **[case]** https://superwall.com/case-studies/preu-ai.md

### Price framing

- **The billed amount is the biggest price.** Apple asks for the billed amount to be "the most prominent pricing
  element"; Google Play calls an annual plan led by its monthly cost a violation. Per-month or per-day figures
  are smaller and below. **[rule]**
  https://developer.apple.com/app-store/subscriptions/ ·
  https://support.google.com/googleplay/android-developer/answer/9900533
- **"Pennies a day" helps for small sums and backfires for large ones** (Gourville 1998; Atlas & Bartels 2018).
  ₺2,74 a day is a small sum, so variant D tests it — under the billed price, never instead of it.
  https://home.uchicago.edu/bartels/papers/Atlas-Bartels-2018-JCR
- **Local currency lifts conversion** (Stripe holdback: signup +4.7%). Paddle already localises. **[large]**
  https://stripe.com/blog/adaptive-pricing-for-subscriptions

### No trial is normal for this category

- Social & Lifestyle has the highest no-trial share of any category, 43.6%; Lifestyle trials carry a −21% LTV
  penalty against direct purchase. **[large]** RevenueCat 2026 (above) · Adapty 2026-03-13 (above).
- Without a trial, the paywall has to sell the product itself — no-trial paywalls lean on an image or a concrete
  benefit, not the trial. **[large]** Adapty *State of Paywalls 2026*.

### Placement

- **Most conversions happen in the first session** (50.6% on day 0) **[large]**, but 7 in 10 paywall views come
  later, and Lifestyle earns 48% of its revenue after the first session. **[large]**
- **A contextual upsell converted worst on one web paywall** (0.87% vs 3.38% after onboarding). **[case]**
  https://adapty.io/blog/app-to-web-paywalls-ios-one-year-data/ — there is no public evidence either way for a
  paywall shown at a usage limit. Stashh's DM traffic arrives *at* the limit, so variant B tests exactly that.

### Payment inside Instagram's browser

- **No wallets in Turkey.** Paddle lists Apple Pay and Google Pay in every country except India and Turkey;
  Turkish buyers type a card. https://developer.paddle.com/concepts/payment-methods/apple-pay
- **Apple Pay is probably unavailable in Instagram's in-app browser anywhere**: WebKit allows it in a web view only
  without injected scripts, and Instagram injects scripts. Inferred, not documented by Apple.
  https://bugs.webkit.org/show_bug.cgi?id=282078 ·
  https://krausefx.com/blog/ios-privacy-instagram-and-facebook-can-track-anything-you-do-on-any-website-in-their-in-app-browser
- So the paywall must read as a card checkout is coming: no "one tap" promises.

### Gen-Z apps on Mobbin

Patterns that recur (Snapchat+, ChatGPT, Claude, Grok, Splitwise, Luma, Lyssna, AllTrails): 3–5 benefit rows;
two plans with an obvious selection; billed total large, monthly figure small; one renewal line beside the button;
Terms · Privacy in the footer; a visible close. Anti-patterns: weekly framing, countdown timers, a price in grey
micro text (NGL), a per-month figure as large as the annual total (Matter).

## What every variant must carry

| # | Item | Source |
|---|---|---|
| 1 | Plan name and period for each option | Apple subscriptions page; HIG — https://developer.apple.com/design/human-interface-guidelines/apple-in-app-purchase |
| 2 | Billed amount, tax-inclusive, as the most prominent price | Apple; Google Play; TR Mesafeli Sözleşmeler Yön. 5(1)(d), 5(4) |
| 3 | Auto-renewal and how to cancel, beside the button | FTC ROSCA; California ARL (AB 2863); TKHK 52/4 |
| 4 | What Premium gives, concretely, before the price | App Review 3.1.2(c) — https://developer.apple.com/app-store/review/guidelines/ |
| 5 | Terms, Privacy and Refund links on the paywall; Terms name Paddle as merchant of record | Apple; Paddle domain review |
| 6 | A visible close and a way back to free use | HIG; App Review 3.1.2(a) |
| 7 | No fake urgency, no struck-through "was" prices | App Review 3.1.2(a); EU Digital Fairness Act proposal (2026-11-11) |
| 8 | Readable legal text (TR: at least 12 pt) | Mesafeli Sözleşmeler Yön. Art. 6(1) |
| 9 | Shown only to people who are not on Premium | HIG |

Every variant meets 1–9: the shared `Terms` part puts "₺999,99 / yıl", the renewal line and Terms · Privacy ·
İade under every button in `--fs-caption` (15 px); the sheet's own close stays; Premium members see their plan,
not an offer. US status: the FTC's Click-to-Cancel rule was vacated on 2025-07-08 and rulemaking reopened in
2026; ROSCA still applies.

Not covered by the paywall, for later:
- **"KDV dahil"** is not stated next to the price (Paddle's checkout shows tax; the paywall should too in TR).
- **14-day withdrawal right** (TR Art. 9, EU CRD): whether Premium falls under the instant-service exception needs
  legal review; the refund page must say either way.
- **iOS (3.1.1(a))**: outside the US storefront the app must sell Premium as an in-app purchase and may not link to
  the web paywall; a web purchase unlocks the app through sign-in only if Premium is also sold in-app (3.1.3(b)).

## The five variants

All five share the same prices, button, legal block and checkout (`premium/checkout.ts`, `premium/offer-parts.tsx`).
Each is a single screen, annual pre-selected, cobalt the only accent.

| | Variant | Hypothesis | Shape |
|---|---|---|---|
| A | **Plans** (`stack`) | The research consensus, done cleanly, beats anything clever | Headline, three benefits (50 analyses a day, only analyses that find places count, credits never expire), two plan cards with the billed price large and "₺83,33 / ay · %36 tasarruf" small |
| B | **Limit** (`limit`) | People from a DM arrive at the limit; naming it converts | A used-up meter, "Bugünkü {free} ücretsiz analiz hakkını kullandın.", when the next free one opens, Premium's 50 in a card, a period switch, and "Ücretsiz hakkı bekle" as the honest way out |
| C | **Brand** (`brand`) | A full-bleed cobalt moment sells the feeling, Gen-Z style | Brand-mode sheet: 50 at hero size, two lines, the plan cards on cobalt with the chosen one white, the white on-brand button |
| D | **Daily** (`daily`) | A small per-day figure (₺2,74) lowers the barrier | One yearly card with the billed price at display size and the per-day line under it; monthly behind a text toggle |
| E | **Yours** (`yours`) | People's own saved places make the value concrete | A fan of the person's saved-place photos, "Reel'lerden 17 mekan kaydettin.", a period switch, the price |

**Outcome (2026-12-08):** the owner chose A, reworked: a slowly turning wheel of the person's saved places
around the headline "Her gün daha çok mekan kaydet.", a three-line checklist, and two upright plan cards with
the saving on the yearly card's edge (`premium/paywall.tsx`, `premium/places-wheel.tsx`). B–E and the side-by-side
board were removed. To preview it on a Premium account: `/app/dev/iab?sheet=premium&as=free`.

## Recommendation

**Ship A (Plans)**, and use B's limit framing as the first A/B test.

- A is the only variant that follows every large-sample finding at once: two plans, annual pre-selected, the
  billed price largest, a short single screen, concrete benefits. It also reads right for every entry point —
  from the map, from the DM assistant's link, at the limit or not.
- B is the most promising challenger because Stashh's traffic arrives at the limit, but the only public evidence
  on contextual paywalls points the other way. That is a test, not a default.
- C breaks the rule that the billed price stays in a calm, legible block (white on cobalt cards), and its hero
  needs a real glossy render that does not exist yet.
- D hides monthly and leads with a per-day framing — legal while the billed price stays largest, but the riskiest
  under Apple's and Google's rules, and for the future iOS app.
- E is empty for new users, who are most of the DM traffic; it falls back to A's headline.

At Stashh's volume a test needs time: at a 5% baseline, detecting a 20% relative lift takes about 9,000 views per
variant (https://superwall.com/blog/how-to-ab-test-a-paywall). Add the variant to `paywall_viewed` before testing.
