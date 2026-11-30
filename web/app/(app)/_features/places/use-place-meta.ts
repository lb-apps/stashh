"use client";

import { useCopy, useIntlLocale, useT } from "@/lib/i18n/provider";
import { usePosition } from "@/lib/platform/location";
import { formatCount } from "@/lib/stashh/format";
import type { SavedPlace } from "@/lib/stashh/types";
import { placeCopy } from "./copy";
import { placeMeta, type KnownFact, type PlaceMeta } from "./place-meta";

export interface PlaceMetaView extends PlaceMeta {
  /** "Open" / "Closed", or null when the hours are unknown. */
  openLabel: string | null;
  /** Spoken name of the rating with its full review count ("Rated 4.6, 1,284 reviews"). */
  ratingLabel: string | null;
  /** Spoken name of the price ("Price level 2 of 4"). */
  priceLabel: string | null;
}

/** `placeMeta` in the reader's locale, from their position, with its labels. `known`: what the screen already says. */
export function usePlaceMeta(place: SavedPlace, { known }: { known?: KnownFact } = {}): PlaceMetaView {
  const t = useT();
  const copy = useCopy(placeCopy);
  const locale = useIntlLocale();
  const origin = usePosition();
  const meta = placeMeta(place, { categoryLabel: t.categories[place.category_group], locale, origin, priceMark: copy.priceMark, known });
  return {
    ...meta,
    openLabel: meta.open == null ? null : meta.open ? copy.open : copy.closed,
    ratingLabel: !meta.rating
      ? null
      : place.rating_count
        ? copy.ratedWithCount(meta.rating, formatCount(place.rating_count, locale))
        : copy.rated(meta.rating),
    priceLabel: place.price_level ? copy.priceLabel(place.price_level) : null,
  };
}
