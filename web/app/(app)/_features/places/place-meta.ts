import { formatCompactCount, formatPriceLevel, formatRating, placeDistance } from "@/lib/stashh/format";
import { isOpenNow } from "@/lib/stashh/selectors";
import type { LatLng, SavedPlace } from "@/lib/stashh/types";

/** What a card, tile or row says about a place beyond its name. Absent facts are null and not drawn. */
export interface PlaceMeta {
  /** "Moda · Coffee" — neighbourhood, then category. */
  subtitle: string;
  /** "4.6", or null when Google has no rating. */
  rating: string | null;
  /** How many reviews the rating rests on, short ("1.2K"); null without a rating or a count. */
  reviews: string | null;
  /** "₺₺", or null when Google has no price level. */
  price: string | null;
  /** "350 m", or null without the reader's position or the place's. */
  distance: string | null;
  /** Open right now; null when the hours are unknown. */
  open: boolean | null;
}

/** What the screen around a place already says about it: a neighbourhood's page, or a category's. */
export type KnownFact = "area" | "category";

export interface PlaceMetaContext {
  categoryLabel: string;
  locale: string;
  origin: LatLng | null;
  /** The currency mark the price level is drawn with. */
  priceMark: string;
  now?: Date;
  /** The fact the screen already shows; the price takes its place in the subtitle. */
  known?: KnownFact;
}

/**
 * The neighbourhood (city when there is none) and the category, either alone
 * when the other is unknown. On a screen that already says one of them
 * (`known`), the other and the price.
 */
export function placeSubtitle(place: SavedPlace, categoryLabel: string, { known, price = null }: { known?: KnownFact; price?: string | null } = {}): string {
  const area = place.district ?? place.city;
  const parts = known === "area" ? [categoryLabel, price] : known === "category" ? [area, price] : [area, categoryLabel];
  return parts.filter(Boolean).join(" · ");
}

export function placeMeta(place: SavedPlace, { categoryLabel, locale, origin, priceMark, now = new Date(), known }: PlaceMetaContext): PlaceMeta {
  const price = formatPriceLevel(place.price_level, priceMark);
  return {
    subtitle: placeSubtitle(place, categoryLabel, { known, price }),
    rating: place.rating != null ? formatRating(place.rating, locale) : null,
    reviews: place.rating != null && place.rating_count ? formatCompactCount(place.rating_count, locale) : null,
    price,
    distance: placeDistance(place, origin, locale),
    open: isOpenNow(place, now),
  };
}
