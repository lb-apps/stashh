/**
 * Every product event the web sends to Mixpanel, and the properties each one
 * carries. A web event's name is coined here and nowhere else: a wrong name, or
 * a missing or extra property, is a compile error at the call site. The DM
 * conversation's events have their own catalog,
 * `instagram/src/analytics/events.ts`; no name is in both.
 *
 * Rules (docs/analytics-plan.md):
 * - snake_case, `object_action`, past tense: what happened, never a component.
 * - Fired where a person acts, from the interface they see. Writes are tracked
 *   once the server confirms them (a mutation's `onSuccess`), so one action is
 *   one event. The backend and the worker send nothing.
 * - Booleans start with `is_`/`has_`; durations carry their unit.
 * - No personal data in properties: no usernames, note text or source URLs.
 */

import type { BillingTask, CategoryGroup, PremiumPeriod } from "@/lib/stashh/types";

/** Where a saved place's card was opened from. */
export type PlaceEntry = "map_pin" | "home" | "list" | "library" | "search" | "area" | "nearby" | "recent" | "category";

/** Where a neighbourhood's page was opened from. */
export type AreaEntry = "home" | "areas" | "search" | "library";

/** Where a category's page was opened from. */
export type CategoryEntry = "home" | "search";

/** How the reader reached the Premium sheet: the DM's link, or the profile's button. */
export type PaywallSource = "dm" | "profile";

export type EventCatalog = {
  /** The DM's Instagram button, on the landing page or a signed-out app screen. */
  instagram_cta_clicked: { surface: "landing" | "pricing" | "signed_out" | "invalid_link" };
  /** A DM map link signed the reader in. */
  map_link_opened: Record<string, never>;
  /** A DM map link could not sign the reader in. */
  map_link_failed: Record<string, never>;

  list_created: { entry: "place" | "empty" };
  list_viewed: { entry: "home" | "library"; place_count: number };
  place_added_to_list: Record<string, never>;

  /** A neighbourhood's page opened. */
  area_viewed: { entry: AreaEntry; place_count: number };
  /** A category's page opened. */
  category_viewed: { entry: CategoryEntry; category: CategoryGroup; place_count: number };
  /** Home's Near you opened on the map ("Show on map"): the places it frames, and whether the reader's position is known. */
  nearby_map_opened: { place_count: number; has_location: boolean };

  place_viewed: { entry: PlaceEntry };
  place_visited: { is_visited: boolean };
  place_note_saved: { has_note: boolean };
  place_removed: Record<string, never>;
  directions_opened: Record<string, never>;
  source_post_opened: { surface: "place" };

  location_permission_answered: { is_granted: boolean; surface: "profile" | "home_prompt" };
  user_signed_out: Record<string, never>;

  /** The paywall came up, for someone on free: from the DM's quota reply, or from the profile. A member's own plan is not counted. */
  paywall_viewed: { source: PaywallSource };
  /** The other plan card was chosen on the paywall (yearly is pre-selected). */
  premium_period_changed: { period: PremiumPeriod };
  /** Premium's button was tapped. `available` is false while it can't be bought here (the fake door). */
  premium_plan_selected: { period: PremiumPeriod; available: boolean };
  /** Paddle's checkout was closed without paying. */
  premium_checkout_closed: { period: PremiumPeriod };
  /** The checkout could not open or the purchase could not go through. */
  premium_checkout_failed: { period: PremiumPeriod };
  /**
   * A purchase went through: `paddle` through Paddle's checkout (RevenueCat), with what it cost
   * (`price` in `currency`'s units, ₺999.99 → 999.99; ISO 4217 code) for revenue reports; `mock`
   * when the owner grants Premium from the paywall while payments are off, which costs nothing.
   */
  premium_purchased:
    | { period: PremiumPeriod; store: "paddle"; price: number; currency: string }
    | { period: PremiumPeriod; store: "mock" };
  /** A Premium member opened Paddle's portal ("Manage subscription"), where they change or cancel. */
  subscription_manage_opened: Record<string, never>;
  /** A task's credits were earned, seen by the reader as they came in. */
  credits_earned: { task: BillingTask; credits: number };
};

export type EventName = keyof EventCatalog;
export type EventProps<N extends EventName> = EventCatalog[N];

/**
 * The events Meta also receives, under the name its Events Manager shows, to
 * build ad audiences from. An event absent from this map never leaves for Meta.
 */
export const metaEvents = {
  map_link_opened: "MapLinkOpened",
} as const satisfies Partial<Record<EventName, string>>;

export type MetaEventName = (typeof metaEvents)[keyof typeof metaEvents];
