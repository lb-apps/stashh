/**
 * A photo as Place Details lists it. Its `name` changes from one answer to the next and expires;
 * its `googleMapsUri` names the same photo every time.
 */
export interface GooglePhotoV1 {
  name: string;
  widthPx?: number;
  heightPx?: number;
  /** The credit Google asks for wherever the photo shows. */
  authorAttributions?: Array<{ displayName?: string; uri?: string; photoUri?: string }>;
  googleMapsUri?: string;
}

/** Google Places API (New) – full place response subset */
export interface GooglePlaceV1 {
  id?: string;
  /** Set when the venue moved: the place it moved to. Its business status is then CLOSED_PERMANENTLY. */
  movedPlaceId?: string;
  displayName?: { text?: string };
  formattedAddress?: string;
  shortFormattedAddress?: string;
  addressComponents?: Array<{ longText: string; types?: string[] }>;
  location?: { latitude?: number; longitude?: number };
  primaryType?: string;
  types?: string[];
  rating?: number;
  userRatingCount?: number;
  priceLevel?: string;
  nationalPhoneNumber?: string;
  websiteUri?: string;
  googleMapsUri?: string;
  businessStatus?: string;
  regularOpeningHours?: unknown;
  /** Offset of the place's local time from UTC, in minutes. */
  utcOffsetMinutes?: number;
  /** Up to 10, in Google's order; absent when Google has none. */
  photos?: GooglePhotoV1[];
}

/**
 * A Place Details answer: the place; `not_found` when Google answered NOT_FOUND, meaning the place id
 * is obsolete; `failed` for any other error, which says nothing about the place.
 */
export type PlaceLookup =
  | { status: "ok"; place: GooglePlaceV1 }
  | { status: "not_found" }
  | { status: "failed" };

/** Result from the Places Text Search API (subset of fields we request). */
export interface TextSearchResult {
  id: string;
  displayName?: { text: string; languageCode?: string };
  shortFormattedAddress?: string;
  location?: { latitude?: number; longitude?: number };
  photos?: Array<{ name: string }>;
  /** Place types (https://developers.google.com/maps/documentation/places/web-service/place-types); a street is `route`. */
  types?: string[];
  primaryType?: string;
}
