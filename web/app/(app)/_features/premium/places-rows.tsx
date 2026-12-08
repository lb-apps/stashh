"use client";

import * as React from "react";
import { PlacePhoto } from "@/lib/discovery/components/PlacePhoto";
import { usePlaces } from "@/lib/stashh/queries";
import { newestFirst } from "@/lib/stashh/selectors";
import type { SavedPlace } from "@/lib/stashh/types";
import { CATEGORY_GLYPH } from "../places/category-glyph";

/**
 * `count` rows of `card` px cards, `gap` px apart, as many cards as cover the width. Each row
 * slides sideways at `speed` px a second, the next row the other way. Each row starts `offset`
 * places further into the person's places, and every other row runs them in reverse order: two
 * rows sliding past each other over the same order would line up for a moment. Under `min`
 * photos the rows would repeat the same few, so there are none. Like the paywall's wheel.
 */
const ROWS = { count: 3, card: 104, gap: 12, speed: 24, offset: 3, min: 4, slots: 27 } as const;
/** A white edge between cards, as Discovery's avatar stacks have, under the floating shadow. */
const EDGE = "0 0 0 3px var(--white), var(--sh-float)";
/** Room around each card for its edge and shadow, px. */
const BREATH = 6;

/**
 * The places a person saved last, as a band of rows of level cards that slide sideways, alternate
 * rows the other way, edge to edge across the sheet. Decoration (the headline under them says what
 * they mean), so hidden from assistive tech, and still for people who ask for reduced motion.
 */
export function PlacesRows() {
  const all = usePlaces().data;
  const photos = React.useMemo(
    () => newestFirst(all ?? []).filter((place) => place.thumbnail_url).slice(0, ROWS.slots),
    [all],
  );
  return photos.length < ROWS.min ? null : <Rows photos={photos} />;
}

function Rows({ photos }: { photos: SavedPlace[] }) {
  const frame = React.useRef<HTMLDivElement>(null);
  const [width, setWidth] = React.useState<number | null>(null);

  // How many cards cover the sheet's width, which only layout knows.
  React.useEffect(() => {
    const element = frame.current;
    if (!element) return;
    const observer = new ResizeObserver(([entry]) => setWidth(entry.contentRect.width));
    observer.observe(element);
    return () => observer.disconnect();
  }, []);

  const pitch = ROWS.card + ROWS.gap;
  // One pass of a row is wider than the sheet, so the second pass is in place as the first leaves.
  const perPass = width === null ? 0 : Math.max(photos.length, Math.ceil(width / pitch) + 1);

  return (
    <div
      ref={frame}
      aria-hidden="true"
      style={{
        marginInline: "calc(-1 * var(--gutter))",
        paddingBlock: BREATH,
        overflow: "hidden",
        display: "flex",
        flexDirection: "column",
        gap: ROWS.gap,
      }}
    >
      {Array.from({ length: ROWS.count }, (_, row) => {
        const n = photos.length;
        const pass = Array.from({ length: perPass }, (_, i) => {
          const at = i + row * ROWS.offset;
          return photos[row % 2 ? n - 1 - (at % n) : at % n];
        });
        return (
          <div key={row} style={{ display: "flex" }}>
            <div
              className="welcome-row"
              style={{
                display: "flex",
                flexShrink: 0,
                animation: `welcome-row ${(perPass * pitch) / ROWS.speed}s linear infinite ${row % 2 ? "reverse" : "normal"}`,
              }}
            >
              {[...pass, ...pass].map((place, i) => (
                <PlacePhoto
                  key={i}
                  src={place.thumbnail_url}
                  category={place.category_group}
                  glyph={CATEGORY_GLYPH[place.category_group]}
                  width={ROWS.card}
                  height={ROWS.card}
                  radius="var(--r-icon-sq)"
                  raised
                  style={{ flexShrink: 0, marginRight: ROWS.gap, overflow: "hidden", boxShadow: EDGE }}
                />
              ))}
            </div>
          </div>
        );
      })}
      <style>{
        "@keyframes welcome-row{to{transform:translateX(-50%)}}" +
        "@media (prefers-reduced-motion: reduce){.welcome-row{animation:none!important}}"
      }</style>
    </div>
  );
}
