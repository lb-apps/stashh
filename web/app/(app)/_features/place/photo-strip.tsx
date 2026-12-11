"use client";

import * as React from "react";
import { PlacePhoto } from "@/lib/discovery/components/PlacePhoto";
import { useCopy } from "@/lib/i18n/provider";
import type { SavedPlace } from "@/lib/stashh/types";
import { CATEGORY_GLYPH } from "../places/category-glyph";
import { placeSheetCopy } from "./copy";
import { SECTION_GAP } from "./parts";

/** Strip photo height, and widths: the lead photo wider, so the strip reads as scrollable. */
const PHOTO_H = 170;
const LEAD_W = 240;
const PHOTO_W = 160;

/**
 * The place's photos in a horizontal, snapping strip that runs to the sheet's
 * edges. Drawn only when there is a photo — the header already shows the
 * category stand-in. `pending` photos still to come are drawn as tiles that
 * look like a photo loading; each photo is a billed Google call, so they are
 * asked for (`onReachMore`) only when the reader scrolls to the first of them.
 */
export function PhotoStrip({
  place,
  photos,
  pending = 0,
  onReachMore,
}: {
  place: SavedPlace;
  photos: string[];
  pending?: number;
  onReachMore?: () => void;
}) {
  const copy = useCopy(placeSheetCopy);
  // The strip scrolling is outside React: the first stand-in tile watches it.
  const askWhenSeen = React.useCallback(
    (tile: HTMLLIElement) => {
      if (!onReachMore) return;
      const observer = new IntersectionObserver(
        ([entry]) => {
          if (entry?.isIntersecting) onReachMore();
        },
        { root: tile.parentElement, threshold: 0.25 },
      );
      observer.observe(tile);
      return () => observer.disconnect();
    },
    [onReachMore],
  );

  if (!photos.length) return null;

  return (
    <ul
      aria-label={copy.photos(place.name)}
      className="ds-scroll-hide"
      style={{
        display: "flex",
        gap: "var(--sp-6)",
        margin: `${SECTION_GAP} calc(-1 * var(--gutter)) 0`,
        padding: "0 var(--gutter) var(--sp-4)",
        listStyle: "none",
        overflowX: "auto",
        scrollSnapType: "x mandatory",
        scrollPaddingInline: "var(--gutter)",
        overscrollBehaviorX: "contain",
        touchAction: "pan-x pan-y",
      }}
    >
      {photos.map((src, i) => (
        <li key={src} style={{ flex: "0 0 auto", scrollSnapAlign: "start" }}>
          <PlacePhoto
            src={src}
            alt={place.name}
            category={place.category_group}
            glyph={CATEGORY_GLYPH[place.category_group]}
            width={i === 0 ? LEAD_W : PHOTO_W}
            height={PHOTO_H}
            radius="var(--r-card)"
            raised
          />
        </li>
      ))}
      {Array.from({ length: pending }, (_, i) => (
        <li key={`next-${i}`} ref={i === 0 ? askWhenSeen : undefined} aria-hidden="true" style={{ flex: "0 0 auto", scrollSnapAlign: "start" }}>
          <PlacePhoto category={place.category_group} width={PHOTO_W} height={PHOTO_H} radius="var(--r-card)" raised />
        </li>
      ))}
    </ul>
  );
}
