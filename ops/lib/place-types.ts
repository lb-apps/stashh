/**
 * Google place data, as GET /internal/v1/ops/places returns it. Every call the backend sends to the
 * Google Places API is counted under its SKU in Google's month: the calendar month in US Pacific time,
 * when Google's free usage resets. Background work (refreshes, a partner's photo fill) stays inside a
 * monthly limit per SKU; what people see is counted and never stops.
 */

/** The SKUs Google bills the backend's calls under. */
export type GoogleSku =
  | "text_search_pro"
  | "nearby_search_pro"
  | "place_details_ids_only"
  | "place_details_pro"
  | "place_details_enterprise"
  | "place_details_photos";

export interface GoogleUsage {
  /** The first day of Google's month, `YYYY-MM-01`. */
  month: string;
  sku: GoogleSku;
  calls: number;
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
  generated_at: string;
  /** Calls a month background work stays inside, for the SKUs that have a limit; 0 turns it off. */
  limits: Partial<Record<GoogleSku, number>>;
  stats: {
    /** This month, `YYYY-MM-01`. */
    month: string;
    /** This month and the five before it; a SKU with no calls in a month has no row. */
    usage: GoogleUsage[];
    /** The 50 most saved of each, with the totals. */
    missing: { total: number; items: MissingPlace[] };
    moved: { total: number; items: MovedPlace[] };
  };
}
