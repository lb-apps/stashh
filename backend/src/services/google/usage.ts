import type { SupabaseClient } from "@supabase/supabase-js";
import type { Logger } from "../../lib/logger.js";
import type { Database } from "../../types/database.js";

/**
 * Google bills the Places API per SKU, and each SKU's free usage resets at midnight US Pacific time
 * on the 1st. Every call the backend sends to Google is counted under its SKU in that month
 * (`google_api_usage`), so the counts read like the lines of Google's bill.
 */
export const GOOGLE_SKUS = [
  "text_search_pro",
  "nearby_search_pro",
  "place_details_ids_only",
  "place_details_pro",
  "place_details_enterprise",
  "place_details_photos",
] as const;

export type GoogleSku = (typeof GOOGLE_SKUS)[number];

/** How a client call is counted. */
export interface GoogleCallOptions {
  /**
   * The call was reserved in advance (`claim_place_refreshes_within_month`,
   * `reserve_google_api_calls`), which counted it: the client does not count it again.
   */
  reserved?: boolean;
}

/**
 * Counts the calls made for people (recognition, the place screen's photos), which never stop at a
 * limit. Background work reserves its calls within a monthly limit instead.
 */
export interface GoogleApiMeter {
  /** Counts one call Google answered. Returns at once and never throws. */
  count(sku: GoogleSku): void;
}

/** Counts nothing: for a process without service-role access. */
export const UNMETERED: GoogleApiMeter = { count() {} };

export class SupabaseGoogleApiMeter implements GoogleApiMeter {
  constructor(
    private readonly db: SupabaseClient<Database>,
    private readonly log: Logger,
  ) {}

  count(sku: GoogleSku): void {
    this.db.rpc("count_google_api_calls", { p_sku: sku, p_calls: 1 }).then(
      ({ error }) => {
        if (error) this.log.warn({ sku, err: error }, "Google call not counted");
      },
      (err: unknown) => this.log.warn({ sku, err }, "Google call not counted"),
    );
  }
}

const PACIFIC_MONTH = new Intl.DateTimeFormat("en-CA", { timeZone: "America/Los_Angeles", year: "numeric", month: "2-digit" });

/** Google's month for a moment, `YYYY-MM`: the calendar month in US Pacific time. */
export function googleBillingMonth(at: Date = new Date()): string {
  return PACIFIC_MONTH.format(at);
}
