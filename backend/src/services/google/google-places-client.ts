import type { Logger } from "../../lib/logger.js";
import type { GooglePhotoV1, GooglePlaceV1, PlaceLookup, TextSearchResult } from "./types.js";
import type { GoogleApiMeter, GoogleCallOptions, GoogleSku } from "./usage.js";

/**
 * Place Details fields for a place screen's details: billed as Place Details Enterprise (rating,
 * review count, hours, phone, website and price are Enterprise fields). `movedPlaceId` and `photos`
 * are IDs Only fields and do not raise the tier (test/google-field-masks.test.ts).
 */
export const PLACE_DETAILS_FIELD_MASK = [
  "id",
  "movedPlaceId",
  "displayName",
  "formattedAddress",
  "shortFormattedAddress",
  "addressComponents",
  "location",
  "primaryType",
  "types",
  "rating",
  "userRatingCount",
  "priceLevel",
  "nationalPhoneNumber",
  "websiteUri",
  "googleMapsUri",
  "businessStatus",
  "regularOpeningHours",
  "utcOffsetMinutes",
  "photos",
].join(",");

/**
 * Place Details fields a list refresh needs: billed as Place Details Pro, which has five times
 * Enterprise's free allowance. No Enterprise field may join it.
 */
export const PLACE_BASICS_FIELD_MASK = [
  "id",
  "movedPlaceId",
  "displayName",
  "businessStatus",
  "primaryType",
  "types",
  "googleMapsUri",
  "utcOffsetMinutes",
  "formattedAddress",
  "shortFormattedAddress",
  "addressComponents",
  "location",
  "photos",
].join(",");

/**
 * Text and Nearby Search fields. Google bills a call at the highest tier among the fields it asks
 * for, so this list stays inside the Pro tier: one Enterprise field (rating, hours, phone, website)
 * would bill every search at the Enterprise rate, with a fifth of Pro's free allowance. A matched
 * place's rating comes from its row, which Place Details fills (test/google-field-masks.test.ts).
 */
export const TEXT_SEARCH_FIELD_MASK = [
  "places.id",
  "places.displayName",
  "places.shortFormattedAddress",
  "places.location",
  "places.photos",
  "places.types",
  "places.primaryType",
].join(",");

export interface NearbySearchParams {
  center: { latitude: number; longitude: number };
  radiusMeters: number;
  /** Place types (Table A) to include; a place matches when it carries any of them. */
  includedTypes: string[];
  maxResultCount?: number;
}

/**
 * Every call Google answers is counted under its SKU (`usage.ts`), unless it was reserved in advance
 * (`options.reserved`).
 */
export interface IGooglePlacesClient {
  /** Text Search candidates in Google's rank order; empty when nothing matched or the call failed. */
  searchText(query: string, maxResultCount?: number): Promise<TextSearchResult[]>;
  /** Places around a point, nearest first; empty when nothing matched or the call failed. */
  searchNearby(params: NearbySearchParams): Promise<TextSearchResult[]>;
  /** Everything a place screen shows ({@link PLACE_DETAILS_FIELD_MASK}, Enterprise). */
  getPlaceDetails(googlePlaceId: string, options?: GoogleCallOptions): Promise<PlaceLookup>;
  /** What a list shows ({@link PLACE_BASICS_FIELD_MASK}, Pro). */
  getPlaceBasics(googlePlaceId: string, options?: GoogleCallOptions): Promise<PlaceLookup>;
  /** The place's photos in Google's order (IDs Only, free); null when the call failed. */
  getPlacePhotos(googlePlaceId: string): Promise<GooglePhotoV1[] | null>;
}

export class GooglePlacesClient implements IGooglePlacesClient {
  constructor(
    private readonly apiKey: string,
    private readonly meter: GoogleApiMeter,
    private readonly log?: Logger,
  ) {}

  async searchText(query: string, maxResultCount = 1): Promise<TextSearchResult[]> {
    const response = await fetch("https://places.googleapis.com/v1/places:searchText", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": this.apiKey,
        "X-Goog-FieldMask": TEXT_SEARCH_FIELD_MASK,
      },
      body: JSON.stringify({ textQuery: query, maxResultCount }),
    });

    if (!response.ok) {
      const body = await response.text().catch(() => "");
      this.log?.error({ query, status: response.status, body: body.slice(0, 300) }, "text search failed");
      return [];
    }
    this.meter.count("text_search_pro");

    const data = (await response.json()) as { places?: TextSearchResult[] };
    return data.places ?? [];
  }

  async searchNearby(params: NearbySearchParams): Promise<TextSearchResult[]> {
    const response = await fetch("https://places.googleapis.com/v1/places:searchNearby", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": this.apiKey,
        "X-Goog-FieldMask": TEXT_SEARCH_FIELD_MASK,
      },
      body: JSON.stringify({
        locationRestriction: { circle: { center: params.center, radius: params.radiusMeters } },
        includedTypes: params.includedTypes,
        maxResultCount: params.maxResultCount ?? 10,
        rankPreference: "DISTANCE",
      }),
    });

    if (!response.ok) {
      const body = await response.text().catch(() => "");
      this.log?.error({ center: params.center, status: response.status, body: body.slice(0, 300) }, "nearby search failed");
      return [];
    }
    this.meter.count("nearby_search_pro");

    const data = (await response.json()) as { places?: TextSearchResult[] };
    return data.places ?? [];
  }

  getPlaceDetails(googlePlaceId: string, options: GoogleCallOptions = {}): Promise<PlaceLookup> {
    return this.lookUp(googlePlaceId, PLACE_DETAILS_FIELD_MASK, "place details", "place_details_enterprise", options);
  }

  getPlaceBasics(googlePlaceId: string, options: GoogleCallOptions = {}): Promise<PlaceLookup> {
    return this.lookUp(googlePlaceId, PLACE_BASICS_FIELD_MASK, "place basics", "place_details_pro", options);
  }

  async getPlacePhotos(googlePlaceId: string): Promise<GooglePhotoV1[] | null> {
    const lookup = await this.lookUp(googlePlaceId, "photos", "place photos", "place_details_ids_only", {});
    if (lookup.status === "failed") return null;
    if (lookup.status === "not_found") return [];
    return (lookup.place.photos ?? []).filter((photo) => Boolean(photo.name));
  }

  private async lookUp(
    googlePlaceId: string,
    fieldMask: string,
    what: string,
    sku: GoogleSku,
    options: GoogleCallOptions,
  ): Promise<PlaceLookup> {
    const url = `https://places.googleapis.com/v1/places/${encodeURIComponent(googlePlaceId)}`;
    let response: Response;
    try {
      response = await fetch(url, {
        method: "GET",
        headers: {
          "Content-Type": "application/json",
          "X-Goog-Api-Key": this.apiKey,
          "X-Goog-FieldMask": fieldMask,
        },
      });
    } catch (err) {
      this.log?.error({ googlePlaceId, err }, `${what} failed`);
      return { status: "failed" };
    }

    if (response.status === 404) {
      this.log?.warn({ googlePlaceId }, `${what}: Google no longer knows this place id`);
      return { status: "not_found" };
    }
    if (!response.ok) {
      const body = await response.text().catch(() => "");
      this.log?.error({ googlePlaceId, status: response.status, body: body.slice(0, 300) }, `${what} failed`);
      return { status: "failed" };
    }
    if (!options.reserved) this.meter.count(sku);

    try {
      return { status: "ok", place: (await response.json()) as GooglePlaceV1 };
    } catch (err) {
      this.log?.error({ googlePlaceId, err }, `${what} answer unreadable`);
      return { status: "failed" };
    }
  }
}
