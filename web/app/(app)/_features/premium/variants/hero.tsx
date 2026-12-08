"use client";

import * as React from "react";
import { PlacePhoto } from "@/lib/discovery/components/PlacePhoto";
import { usePlaces } from "@/lib/stashh/queries";
import { newestFirst } from "@/lib/stashh/selectors";
import type { SavedPlace } from "@/lib/stashh/types";
import { CATEGORY_GLYPH } from "../../places/category-glyph";

/**
 * The wheel: `slots` cards of `card` px, close enough that each overlaps the
 * one before it, round a circle of `radius` px whose centre sits `drop` px under
 * the hero's bottom edge, so its upper half shows, curving down past both sides
 * of the headline: a headline no wider than `inner` px clears every card at
 * every angle. The subtitle is wider, so it sits under the wheel.
 * One clockwise turn in `turn` seconds. Under `min` photos the wheel would
 * repeat the same few, so the headline stands alone.
 */
const WHEEL = { slots: 27, min: 4, card: 88, radius: 340, drop: 173, inner: 320, turn: 120 } as const;
/** A white edge between overlapping cards, as Discovery's avatar stacks have, under the floating shadow. */
const EDGE = "0 0 0 3px var(--white), var(--sh-float)";
/** Room above the top card for its edge and shadow, px. */
const HEADROOM = 6;

/**
 * The places a person saved last, as level cards riding the top half of a big
 * wheel that turns slowly clockwise, with the paywall's headline inside the
 * arc and any subtitle under it. The cards are decoration (the headline says
 * what they mean), so they are hidden from assistive tech. Still for people
 * who ask for reduced motion.
 */
export function PlacesWheel({ headline, sub }: { headline: React.ReactNode; sub?: React.ReactNode }) {
  const all = usePlaces().data;
  const photos = React.useMemo(
    () => newestFirst(all ?? []).filter((place) => place.thumbnail_url).slice(0, WHEEL.slots),
    [all],
  );
  return (
    <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-3)", textAlign: "center" }}>
      {photos.length < WHEEL.min ? headline : <Wheel photos={photos}>{headline}</Wheel>}
      {sub}
    </div>
  );
}

function Wheel({ photos, children }: { photos: SavedPlace[]; children: React.ReactNode }) {
  const height = WHEEL.radius + WHEEL.card / 2 + HEADROOM - WHEEL.drop;
  return (
    <div style={{ position: "relative", height, marginInline: "calc(-1 * var(--gutter))", overflow: "hidden" }}>
      <div
        aria-hidden="true"
        className="paywall-wheel"
        style={{ position: "absolute", left: "50%", top: height + WHEEL.drop, animation: `paywall-wheel ${WHEEL.turn}s linear infinite` }}
      >
        {Array.from({ length: WHEEL.slots }, (_, i) => {
          const place = photos[i % photos.length];
          const angle = (i / WHEEL.slots) * 360;
          return (
            // Out along the spoke, then turned back, so every card starts level…
            <div key={i} style={{ position: "absolute", transform: `rotate(${angle}deg) translateX(${WHEEL.radius}px) rotate(${-angle}deg)` }}>
              {/* …and turns back as the wheel turns, so it stays level: a gondola, not a spoke. */}
              <div
                className="paywall-wheel-card"
                style={{
                  width: WHEEL.card,
                  height: WHEEL.card,
                  margin: -WHEEL.card / 2,
                  animation: `paywall-wheel ${WHEEL.turn}s linear infinite reverse`,
                }}
              >
                <PlacePhoto
                  src={place.thumbnail_url}
                  category={place.category_group}
                  glyph={CATEGORY_GLYPH[place.category_group]}
                  width={WHEEL.card}
                  height={WHEEL.card}
                  radius="var(--r-icon-sq)"
                  raised
                  style={{ overflow: "hidden", boxShadow: EDGE }}
                />
              </div>
            </div>
          );
        })}
      </div>
      {/* Inside the arc, sitting on its diameter. */}
      <div style={{ position: "absolute", insetInline: 0, bottom: 0, zIndex: 1, maxWidth: WHEEL.inner, margin: "0 auto" }}>
        {children}
      </div>
      <style>{
        "@keyframes paywall-wheel{to{transform:rotate(360deg)}}" +
        "@media (prefers-reduced-motion: reduce){.paywall-wheel,.paywall-wheel-card{animation:none!important}}"
      }</style>
    </div>
  );
}
