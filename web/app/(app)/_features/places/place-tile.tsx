"use client";

import * as React from "react";
import { OpenChip } from "@/lib/discovery/components/OpenChip";
import { PlacePhoto } from "@/lib/discovery/components/PlacePhoto";
import { BUTTON_RESET, usePressable } from "@/lib/discovery/use-pressable";
import type { SavedPlace } from "@/lib/stashh/types";
import { CATEGORY_GLYPH } from "./category-glyph";
import type { KnownFact } from "./place-meta";
import { PlaceCaption, PlaceSticker } from "./place-parts";
import { usePlaceMeta } from "./use-place-meta";

/** Tile width in px; the photo is square at the same size. */
const TILE_W = 158;
const STICKER = { width: 34, height: 29, glyph: 16 } as const;

/**
 * A "Saved spots" tile: a free-standing square photo with the category sticker in
 * its corner, then the same caption as a card. The whole tile opens the place.
 *
 * `rail` (home): its fixed width; the subtitle is neighbourhood · category.
 * `grid` (a neighbourhood's or a category's own screen): it fills its cell,
 * still square, and the open sign shows on the photo, as on a Near you card.
 * The fact the screen already says (`known`) gives way to the price in the subtitle.
 */
export function PlaceTile({
  place,
  onOpen,
  variant = "rail",
  known,
}: {
  place: SavedPlace;
  onOpen: (place: SavedPlace) => void;
  variant?: "rail" | "grid";
  known?: KnownFact;
}) {
  const fill = variant === "grid";
  const meta = usePlaceMeta(place, { known });
  const press = usePressable<HTMLButtonElement>();

  return (
    <button
      type="button"
      onClick={() => onOpen(place)}
      {...press.handlers}
      style={{ ...BUTTON_RESET, display: "block", flex: "0 0 auto", width: fill ? "100%" : TILE_W, minWidth: 0, textAlign: "left", borderRadius: "var(--r-cta)", ...press.style }}
    >
      <PlacePhoto
        src={place.thumbnail_url}
        category={place.category_group}
        glyph={CATEGORY_GLYPH[place.category_group]}
        height={fill ? undefined : TILE_W}
        aspectRatio={fill ? 1 : undefined}
        radius="var(--r-cta)"
        raised
      >
        <PlaceSticker place={place} width={STICKER.width} height={STICKER.height} glyphSize={STICKER.glyph} style={{ left: "var(--sp-7)", bottom: "var(--sp-6)" }} />
        {fill && meta.openLabel ? (
          <OpenChip open={meta.open === true} style={{ position: "absolute", left: "var(--sp-6)", top: "var(--sp-5)" }}>
            {meta.openLabel}
          </OpenChip>
        ) : null}
      </PlacePhoto>
      <PlaceCaption name={place.name} meta={meta} style={{ marginTop: "var(--sp-5)" }} />
    </button>
  );
}
