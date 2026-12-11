import type { Logger } from "../../lib/logger.js";
import type { GooglePlaceV1, TextSearchResult } from "./types.js";

const PLACE_DETAILS_FIELD_MASK = [
  "id",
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

export interface IGooglePlacesClient {
  /** Text Search candidates in Google's rank order; empty when nothing matched or the call failed. */
  searchText(query: string, maxResultCount?: number): Promise<TextSearchResult[]>;
  /** Places around a point, nearest first; empty when nothing matched or the call failed. */
  searchNearby(params: NearbySearchParams): Promise<TextSearchResult[]>;
  getPlaceDetails(googlePlaceId: string): Promise<GooglePlaceV1 | null>;
  getPlacePhotos(googlePlaceId: string): Promise<string[]>;
}

export class GooglePlacesClient implements IGooglePlacesClient {
  constructor(
    private readonly apiKey: string,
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

    const data = (await response.json()) as { places?: TextSearchResult[] };
    return data.places ?? [];
  }

  async getPlaceDetails(googlePlaceId: string): Promise<GooglePlaceV1 | null> {
    const url = `https://places.googleapis.com/v1/places/${encodeURIComponent(googlePlaceId)}`;
    const response = await fetch(url, {
      method: "GET",
      headers: {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": this.apiKey,
        "X-Goog-FieldMask": PLACE_DETAILS_FIELD_MASK,
      },
    });

    if (!response.ok) {
      const body = await response.text().catch(() => "");
      this.log?.error({ googlePlaceId, status: response.status, body: body.slice(0, 300) }, "place details failed");
      return null;
    }

    return (await response.json()) as GooglePlaceV1;
  }

  async getPlacePhotos(googlePlaceId: string): Promise<string[]> {
    const url = `https://places.googleapis.com/v1/places/${encodeURIComponent(googlePlaceId)}`;
    const response = await fetch(url, {
      method: "GET",
      headers: {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": this.apiKey,
        "X-Goog-FieldMask": "photos",
      },
    });

    if (!response.ok) {
      this.log?.debug({ googlePlaceId, status: response.status }, "place photos failed");
      return [];
    }

    const data = (await response.json()) as { photos?: Array<{ name: string }> };
    return (data.photos ?? []).map((p) => p.name).filter(Boolean);
  }
}
