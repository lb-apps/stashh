import type { RecognitionResultPlace } from "../recognitions/service.js";
import type { Database, Json } from "../../types/database.js";
import type { GooglePlaceV1 } from "../../services/google/types.js";

type PlacesInsert = Database["public"]["Tables"]["places"]["Insert"];
type PlacesUpdate = Database["public"]["Tables"]["places"]["Update"];

const PRICE_LEVEL_MAP: Record<string, number> = {
  PRICE_LEVEL_FREE: 0,
  PRICE_LEVEL_INEXPENSIVE: 1,
  PRICE_LEVEL_MODERATE: 2,
  PRICE_LEVEL_EXPENSIVE: 3,
  PRICE_LEVEL_VERY_EXPENSIVE: 4,
};

type AddressComponent = { longText: string; types?: string[] };

/**
 * Google Places API address component types, ordered by semantic accuracy.
 *
 * city — "An incorporated city or town political entity" (Google docs).
 *   locality     → the only type Google explicitly defines as a city/town; covers
 *                  US, Germany, France, Japan, Brazil, India, and most of the world.
 *   postal_town  → UK grouping used instead of locality (e.g. "London").
 *   administrative_area_level_1 → last resort for countries where locality is
 *                  absent and level_1 represents the city itself (e.g. Turkey: "İstanbul",
 *                  Singapore, Hong Kong, city-states). Note: in federal countries (US, DE,
 *                  BR) level_1 = state — but locality is always present there so this
 *                  fallback is never reached.
 *
 * district — the sub-city area (neighbourhood / ilçe / arrondissement / ward).
 *   sublocality_level_1 → Turkey (ilçe: Şişli, Kadıköy), Japan (ku), India
 *   sublocality         → generic sub-city grouping
 *   neighborhood        → US, parts of EU
 *   administrative_area_level_2 → county/district level; used as district fallback
 *                  for countries where sublocality is absent (e.g. some Middle East).
 *                  In Turkey this correctly maps to ilçe when sublocality_level_1
 *                  is missing.
 */
const CITY_TYPES = [
  "locality",
  "postal_town",
  "administrative_area_level_1",
] as const;

const DISTRICT_TYPES = [
  "sublocality_level_1",
  "sublocality",
  "neighborhood",
  "administrative_area_level_2",
] as const;

function extractComponent(
  components: AddressComponent[] | undefined,
  types: readonly string[],
): string | null {
  if (!components) return null;
  for (const type of types) {
    const match = components.find((c) => c.types?.includes(type));
    if (match) return match.longText;
  }
  return null;
}

function extractOpeningHoursPeriods(hours: unknown): unknown[] | null {
  if (!hours || typeof hours !== "object") return null;
  const periods = (hours as Record<string, unknown>).periods;
  return Array.isArray(periods) ? periods : null;
}

export function mapGooglePlaceV1ToPlacesInsert(
  g: GooglePlaceV1,
  overrides: Partial<PlacesInsert> = {},
): PlacesInsert {
  const lat = g.location?.latitude ?? 0;
  const lng = g.location?.longitude ?? 0;
  const priceLevel = g.priceLevel ? (PRICE_LEVEL_MAP[g.priceLevel] ?? null) : null;

  return {
    google_place_id: g.id ?? null,
    name: g.displayName?.text ?? "Unknown place",
    address: g.formattedAddress ?? null,
    short_formatted_address: g.shortFormattedAddress ?? null,
    city: extractComponent(g.addressComponents, CITY_TYPES),
    district: extractComponent(g.addressComponents, DISTRICT_TYPES),
    country: extractComponent(g.addressComponents, ["country"]),
    location:
      lat !== 0 || lng !== 0
        ? { latitude: lat, longitude: lng }
        : null,
    category: g.primaryType ?? null,
    rating: g.rating ?? null,
    rating_count: g.userRatingCount ?? null,
    price_level: priceLevel,
    phone_number: g.nationalPhoneNumber ?? null,
    website_url: g.websiteUri ?? null,
    google_maps_uri: g.googleMapsUri ?? null,
    business_status: g.businessStatus?.toLowerCase() ?? null,
    types: (g.types ?? null) as Json | null,
    opening_hours: (g.regularOpeningHours != null ? extractOpeningHoursPeriods(g.regularOpeningHours) : null) as Json | null,
    utc_offset_minutes: g.utcOffsetMinutes ?? null,
    thumbnail_url: null,
    instagram_username: null,
    recommendations: [],
    ...overrides,
  };
}

/**
 * A basics refresh (Place Details Pro) as a patch of the row's Google-owned columns. What the
 * place is and where it is — name, address and its parts, location, Maps link, UTC offset — keeps
 * the stored value when Google leaves it out, so a gap never blanks the row. Status, category,
 * types and the moved place follow Google: left out means Google has none now.
 */
export function mapGooglePlaceToBasicsPatch(g: GooglePlaceV1): PlacesUpdate {
  const patch: PlacesUpdate = {
    business_status: g.businessStatus?.toLowerCase() ?? null,
    category: g.primaryType ?? null,
    types: (g.types ?? null) as Json | null,
    google_moved_place_id: g.movedPlaceId ?? null,
  };
  const name = g.displayName?.text?.trim();
  if (name) patch.name = name;
  if (g.formattedAddress) patch.address = g.formattedAddress;
  if (g.shortFormattedAddress) patch.short_formatted_address = g.shortFormattedAddress;
  const city = extractComponent(g.addressComponents, CITY_TYPES);
  if (city) patch.city = city;
  const district = extractComponent(g.addressComponents, DISTRICT_TYPES);
  if (district) patch.district = district;
  const country = extractComponent(g.addressComponents, ["country"]);
  if (country) patch.country = country;
  const { latitude, longitude } = g.location ?? {};
  if (
    typeof latitude === "number" &&
    typeof longitude === "number" &&
    (latitude !== 0 || longitude !== 0) &&
    Math.abs(latitude) <= 90 &&
    Math.abs(longitude) <= 180
  ) {
    patch.location = { latitude, longitude };
  }
  if (g.googleMapsUri) patch.google_maps_uri = g.googleMapsUri;
  if (typeof g.utcOffsetMinutes === "number") patch.utc_offset_minutes = g.utcOffsetMinutes;
  return patch;
}

/**
 * A details refresh (Place Details Enterprise): the basics, plus the rating, review count, price,
 * phone, website and hours, which follow Google — left out means the venue has none now.
 */
export function mapGooglePlaceToDetailsPatch(g: GooglePlaceV1): PlacesUpdate {
  return {
    ...mapGooglePlaceToBasicsPatch(g),
    rating: g.rating ?? null,
    rating_count: g.userRatingCount ?? null,
    price_level: g.priceLevel ? (PRICE_LEVEL_MAP[g.priceLevel] ?? null) : null,
    phone_number: g.nationalPhoneNumber ?? null,
    website_url: g.websiteUri ?? null,
    opening_hours: extractOpeningHoursPeriods(g.regularOpeningHours) as Json | null,
  };
}

export function recognitionItemToPlacesInsert(item: RecognitionResultPlace): PlacesInsert {
  return {
    google_place_id: item.google_place_id,
    name: item.name,
    address: item.address || null,
    city: null,
    district: null,
    country: null,
    location: item.location ?? null,
    category: null,
    rating: item.rating,
    price_level: null,
    phone_number: null,
    website_url: null,
    rating_count: null,
    business_status: null,
    google_maps_uri: null,
    types: null,
    opening_hours: null,
    utc_offset_minutes: null,
    short_formatted_address: null,
    thumbnail_url: item.thumbnail_url ?? null,
    instagram_username: item.instagram_username ?? null,
    recommendations: (item.recommendations ?? []) as unknown as Json,
  };
}

/**
 * The groups clients draw places by: one pin colour, icon and filter chip each. Every
 * client reads `category_group` instead of mapping Google types itself, so web and iOS
 * always agree. `rooftop` has no Google type yet; it is reserved for list covers and a
 * future signal. `default` is everything else.
 */
export const CATEGORY_GROUPS = [
  "coffee",
  "food",
  "bar",
  "rooftop",
  "sweets",
  "bakery",
  "wine",
  "park",
  "view",
  "market",
  "default",
] as const;

export type CategoryGroup = (typeof CATEGORY_GROUPS)[number];

/** Google Places (New) types per group, Table A. Checked in this order, so wine wins over bar. */
const GROUP_TYPES: ReadonlyArray<readonly [CategoryGroup, ReadonlySet<string>]> = [
  ["wine", new Set(["wine_bar", "winery"])],
  ["coffee", new Set(["coffee_shop", "cafe", "cafeteria", "tea_house", "coffee_roastery", "coffee_stand"])],
  ["bakery", new Set(["bakery", "bagel_shop"])],
  [
    "sweets",
    new Set([
      "ice_cream_shop",
      "dessert_shop",
      "dessert_restaurant",
      "confectionery",
      "candy_store",
      "chocolate_shop",
      "chocolate_factory",
      "donut_shop",
      "pastry_shop",
      "acai_shop",
    ]),
  ],
  [
    "bar",
    new Set([
      "bar",
      "pub",
      "night_club",
      "cocktail_bar",
      "lounge_bar",
      "sports_bar",
      "irish_pub",
      "hookah_bar",
      "brewery",
      "brewpub",
      "beer_garden",
      "gastropub",
    ]),
  ],
  ["park", new Set(["park", "national_park", "state_park", "city_park", "garden", "botanical_garden", "dog_park", "hiking_area"])],
  ["view", new Set(["observation_deck", "scenic_spot", "vista_point", "lookout"])],
  ["market", new Set(["market", "farmers_market", "flea_market", "supermarket", "grocery_store", "food_market"])],
];

/** Generic food types; any `*_restaurant` is food too, after the specific groups above. */
const FOOD_TYPES = new Set([
  "restaurant",
  "food",
  "food_court",
  "meal_takeaway",
  "meal_delivery",
  "sandwich_shop",
  "diner",
  "deli",
  "bistro",
  "steak_house",
]);

function groupOfType(type: string): CategoryGroup | null {
  for (const [group, types] of GROUP_TYPES) {
    if (types.has(type)) return group;
  }
  if (FOOD_TYPES.has(type) || type.endsWith("_restaurant")) return "food";
  return null;
}

/**
 * The group of a place: its Google primary type decides, then its other types in Google's
 * order, else `default`.
 */
export function categoryGroup(category: string | null, types: Json | null): CategoryGroup {
  const candidates = [category, ...(Array.isArray(types) ? types : [])];
  for (const type of candidates) {
    if (typeof type !== "string") continue;
    const group = groupOfType(type);
    if (group) return group;
  }
  return "default";
}
