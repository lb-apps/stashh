"use client";

import * as React from "react";
import { PlacePhoto } from "@/lib/discovery/components/PlacePhoto";
import { usePlaces } from "@/lib/stashh/queries";
import { newestFirst } from "@/lib/stashh/selectors";
import type { SavedPlace } from "@/lib/stashh/types";
import { CATEGORY_GLYPH } from "../places/category-glyph";

/**
 * Cards at least `minCard` px, `gap` px apart: as many whole rows as the height holds at that
 * size, then each card grown so those rows fill the height exactly, leaving no band above or
 * below; as many cards as cover the width. Each row slides sideways at `speed` px a second, the
 * next row the other way. Each row
 * starts `offset` places further into the person's places, so no two rows line up. Under `min`
 * photos the rows would repeat the same few, so there are none. Like the paywall's wheel.
 */
const ROWS = { minCard: 104, gap: 12, speed: 24, offset: 3, min: 4, slots: 27 } as const;
/** A white edge between cards, as Discovery's avatar stacks have, under the floating shadow. */
const EDGE = "0 0 0 3px var(--white), var(--sh-float)";
/** Room around each card for its edge and shadow, px. */
const BREATH = 6;

/**
 * The places a person saved last, filling the height the sheet gives it with rows of level cards
 * that slide sideways, alternate rows the other way. Decoration (the headline under them says what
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
  const [size, setSize] = React.useState<{ width: number; height: number } | null>(null);

  // The rows fit the space the sheet leaves above the headline, which only layout knows.
  React.useEffect(() => {
    const element = frame.current;
    if (!element) return;
    const observer = new ResizeObserver(([entry]) => {
      const { width, height } = entry.contentRect;
      setSize((last) => (last?.width === width && last.height === height ? last : { width, height }));
    });
    observer.observe(element);
    return () => observer.disconnect();
  }, []);

  const rows = size ? Math.max(0, Math.floor((size.height + ROWS.gap) / (ROWS.minCard + ROWS.gap))) : 0;
  const card = size && rows ? Math.floor((size.height - (rows - 1) * ROWS.gap) / rows) : ROWS.minCard;
  const pitch = card + ROWS.gap;
  // One pass of a row is wider than the sheet, so the second pass is in place as the first leaves.
  const perPass = size ? Math.max(photos.length, Math.ceil(size.width / pitch) + 1) : 0;

  return (
    <div
      ref={frame}
      aria-hidden="true"
      style={{
        flex: 1,
        minHeight: 0,
        marginInline: "calc(-1 * var(--gutter))",
        paddingBlock: BREATH,
        overflow: "hidden",
        display: "flex",
        flexDirection: "column",
        justifyContent: "center",
        gap: ROWS.gap,
      }}
    >
      {Array.from({ length: rows }, (_, row) => {
        const pass = Array.from({ length: perPass }, (_, i) => photos[(i + row * ROWS.offset) % photos.length]);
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
                  width={card}
                  height={card}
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
