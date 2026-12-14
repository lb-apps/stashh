import type { Logger } from "../../lib/logger.js";
import type { IGooglePlacesClient } from "../../services/google/google-places-client.js";
import { mapGooglePlaceToBasicsPatch, mapGooglePlaceToDetailsPatch } from "./mapper.js";
import type { IPlacePhotos } from "./photos.js";
import type { ClaimedRefresh, PlacesRepository, RefreshTier } from "./repository.js";

/**
 * From config; a monthly limit or the per-response maximum at 0 turns its part off. A tier's limit is
 * its Google SKU's calls a month, the calls made for people included: basics are Place Details Pro,
 * details Place Details Enterprise.
 */
export interface RefreshSettings {
  basicsStaleDays: number;
  basicsMonthlyLimit: number;
  detailsStaleDays: number;
  detailsMonthlyLimit: number;
  /** A partner's places get details at this age instead of `detailsStaleDays`, in the same limit. */
  partnerDetailsStaleDays: number;
  /** Most places one response refreshes. */
  maxPerResponse: number;
}

export type RefreshOutcome = "ok" | "moved" | "missing" | "failed";

/** What one claim did, as its log line says. */
export type RefreshBatch = { tier: RefreshTier; claimed: number } & Record<RefreshOutcome, number>;

/**
 * Keeps a place's Google data current when someone looks at it. Every method returns at once and
 * never throws: the response is served from the row and the refresh runs behind it, so the next look
 * shows the fresh values.
 */
export interface IPlaceRefresher {
  /** A page of places a list shows: basics (Place Details Pro) for the ones past their age. */
  refreshBasics(placeIds: string[]): void;
  /** The place screen: details (Enterprise) when due and within the month's limit, else basics. */
  refreshOnDetail(placeId: string): void;
  /**
   * The places a partner builds pages from (`/partner/v1/places`): details when older than the
   * partner's age, within the per-response cap and the details limit; basics for the rest.
   */
  refreshForPartner(placeIds: string[]): void;
}

/** Refreshes nothing: for a process without service-role access. */
export const NO_REFRESH: IPlaceRefresher = {
  refreshBasics() {},
  refreshOnDetail() {},
  refreshForPartner() {},
};

/** Google calls one batch makes at a time. */
const PARALLEL_CALLS = 4;

export class PlaceRefresher implements IPlaceRefresher {
  constructor(
    private readonly repo: Pick<PlacesRepository, "claimPlaceRefreshes" | "updatePlace">,
    private readonly google: Pick<IGooglePlacesClient, "getPlaceBasics" | "getPlaceDetails">,
    private readonly photos: Pick<IPlacePhotos, "keepInStep">,
    private readonly settings: RefreshSettings,
    private readonly log: Logger,
  ) {}

  refreshBasics(placeIds: string[]): void {
    this.behind(this.refreshBasicsNow(placeIds), "basics");
  }

  refreshOnDetail(placeId: string): void {
    this.behind(this.refreshOnDetailNow(placeId), "details");
  }

  refreshForPartner(placeIds: string[]): void {
    this.behind(this.refreshForPartnerNow(placeIds), "details");
  }

  /** {@link refreshBasics}, awaited; null when nothing was claimed. */
  async refreshBasicsNow(placeIds: string[]): Promise<RefreshBatch | null> {
    const ids = [...new Set(placeIds)];
    const { basicsStaleDays, basicsMonthlyLimit, maxPerResponse } = this.settings;
    if (ids.length === 0 || basicsMonthlyLimit <= 0 || maxPerResponse <= 0) return null;
    const claimed = await this.repo.claimPlaceRefreshes({
      placeIds: ids,
      tier: "basics",
      staleDays: basicsStaleDays,
      max: maxPerResponse,
      monthlyLimit: basicsMonthlyLimit,
    });
    return this.refresh("basics", claimed);
  }

  /** {@link refreshOnDetail}, awaited; null when nothing was claimed. */
  async refreshOnDetailNow(placeId: string): Promise<RefreshBatch | null> {
    const { detailsStaleDays, detailsMonthlyLimit } = this.settings;
    if (detailsMonthlyLimit > 0) {
      const claimed = await this.repo.claimPlaceRefreshes({
        placeIds: [placeId],
        tier: "details",
        staleDays: detailsStaleDays,
        max: 1,
        monthlyLimit: detailsMonthlyLimit,
      });
      if (claimed.length > 0) return this.refresh("details", claimed);
    }
    return this.refreshBasicsNow([placeId]);
  }

  /** {@link refreshForPartner}, awaited: the batches that claimed something. */
  async refreshForPartnerNow(placeIds: string[]): Promise<RefreshBatch[]> {
    const ids = [...new Set(placeIds)];
    const { partnerDetailsStaleDays, detailsMonthlyLimit, maxPerResponse } = this.settings;
    const batches: RefreshBatch[] = [];
    if (ids.length === 0) return batches;
    if (detailsMonthlyLimit > 0 && maxPerResponse > 0) {
      const claimed = await this.repo.claimPlaceRefreshes({
        placeIds: ids,
        tier: "details",
        staleDays: partnerDetailsStaleDays,
        max: maxPerResponse,
        monthlyLimit: detailsMonthlyLimit,
      });
      const details = await this.refresh("details", claimed);
      if (details) batches.push(details);
    }
    // A place refreshed just now, or still claimed after a failed call, is not due for basics.
    const basics = await this.refreshBasicsNow(ids);
    if (basics) batches.push(basics);
    return batches;
  }

  private behind(work: Promise<unknown>, tier: RefreshTier): void {
    work.catch((err: unknown) => {
      this.log.warn({ tier, err }, "place refresh not started");
    });
  }

  private async refresh(tier: RefreshTier, claimed: ClaimedRefresh[]): Promise<RefreshBatch | null> {
    if (claimed.length === 0) return null;
    const batch: RefreshBatch = { tier, claimed: claimed.length, ok: 0, moved: 0, missing: 0, failed: 0 };
    for (let start = 0; start < claimed.length; start += PARALLEL_CALLS) {
      const outcomes = await Promise.all(claimed.slice(start, start + PARALLEL_CALLS).map((place) => this.refreshOne(tier, place)));
      for (const outcome of outcomes) batch[outcome] += 1;
    }
    this.log.info(batch, "places refreshed from Google");
    return batch;
  }

  /**
   * One place. A failed call changes nothing: its claim runs out in 5 minutes and a later look
   * tries again. NOT_FOUND marks the place missing. An answer rewrites the Google-owned columns
   * of the tier, both timestamps for details, and brings the kept photos in step with Google's list.
   * The claim reserved the call, so the client does not count it again.
   */
  private async refreshOne(tier: RefreshTier, place: ClaimedRefresh): Promise<RefreshOutcome> {
    try {
      const lookup =
        tier === "details"
          ? await this.google.getPlaceDetails(place.google_place_id, { reserved: true })
          : await this.google.getPlaceBasics(place.google_place_id, { reserved: true });
      if (lookup.status === "failed") return "failed";

      const now = new Date().toISOString();
      if (lookup.status === "not_found") {
        await this.repo.updatePlace(place.place_id, { google_missing_at: now, google_refresh_claimed_at: null });
        return "missing";
      }

      const patch = tier === "details" ? mapGooglePlaceToDetailsPatch(lookup.place) : mapGooglePlaceToBasicsPatch(lookup.place);
      await this.repo.updatePlace(place.place_id, {
        ...patch,
        google_basics_refreshed_at: now,
        ...(tier === "details" ? { google_details_refreshed_at: now } : {}),
        google_refresh_claimed_at: null,
        google_missing_at: null,
      });
      await this.photos.keepInStep(place.place_id, patch.name ?? place.name, lookup.place.photos ?? []);
      return lookup.place.movedPlaceId ? "moved" : "ok";
    } catch (err) {
      this.log.warn({ placeId: place.place_id, tier, err }, "place refresh not saved");
      return "failed";
    }
  }
}
