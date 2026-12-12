import type { OpsRange } from "./ops-types";

/**
 * Google place data, as GET /internal/v1/ops/places returns it. A place's Google data is refreshed
 * when someone looks at it, in two tiers with their own age and daily budget: basics (name, status,
 * category, address, location) for the places a page shows, details (rating, hours, phone, website)
 * for the place screen. Days are UTC, as `place_refresh_usage` counts them.
 */

export type RefreshTier = "basics" | "details";

export interface RefreshDay {
  /** The UTC day, `YYYY-MM-DD`. */
  bucket: string;
  basics: number;
  details: number;
}

/** A place to look at by hand. */
interface PlaceToCheck {
  id: string;
  name: string;
  google_place_id: string;
  /** People who saved it. */
  saves: number;
}

/** Google answered NOT_FOUND; it is asked again 30 days later. */
export interface MissingPlace extends PlaceToCheck {
  missing_since: string;
}

/** Google moved the venue to a new place id; the row keeps the old one. */
export interface MovedPlace extends PlaceToCheck {
  moved_to: string;
}

export interface PlaceOps {
  range: OpsRange;
  since: string;
  bucket: "day";
  generated_at: string;
  /** Refreshes a tier may make per UTC day; 0 turns it off. */
  budgets: Record<RefreshTier, number>;
  stats: {
    today: Record<RefreshTier, number>;
    series: RefreshDay[];
    /** The 50 most saved of each, with the totals. */
    missing: { total: number; items: MissingPlace[] };
    moved: { total: number; items: MovedPlace[] };
  };
}
