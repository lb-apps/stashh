"use client";

import * as React from "react";
import { PlacePhoto } from "@/lib/discovery/components/PlacePhoto";
import { TEXT_SECONDARY_STRONG, TITLE_3 } from "@/lib/discovery/pending-tokens";
import { BUTTON_RESET, usePressable } from "@/lib/discovery/use-pressable";
import type { Area } from "@/lib/stashh/selectors";
import { staticMapUrl } from "../map/static-map";

/** Tile sizes in px: the neighbourhood with the most saves leads, wider than the rest. */
const TILE_H = 136;
const TILE_W = { lead: 212, rest: 138 } as const;
/** In a grid the tile fills its cell; its map is drawn for the widest cell, two to a row on a large phone, and cropped to narrower ones. */
const GRID_MAP_W = 192;
/** The "see all" slot at the end of the rail, and its dashed outline, in px. */
const ALL_W = 96;
const DASH = 2;
/** A white halo round the name and count, for the streets that still show through. */
const HALO = "0 0 6px var(--white), 0 0 2px var(--white)";

/**
 * A neighbourhood (or a city) as the guides' cards draw it: its streets at
 * street level, and its name large in the middle with how
 * many places are saved there under it. The whole tile opens its places. On a
 * rail it has a set width, the `lead` tile wider; in a `grid` it fills its cell.
 */
export function NeighbourhoodTile({
  area,
  variant = "rail",
  lead = false,
  meta,
  label,
  onOpen,
}: {
  area: Area;
  variant?: "rail" | "grid";
  lead?: boolean;
  /** Under the name: how many places ("36 mekan"). */
  meta: string;
  /** What a screen reader hears: the name and the count in words. */
  label: string;
  onOpen: (area: Area) => void;
}) {
  const press = usePressable<HTMLButtonElement>();
  const grid = variant === "grid";
  const width = lead ? TILE_W.lead : TILE_W.rest;

  return (
    <button
      type="button"
      aria-label={label}
      onClick={() => onOpen(area)}
      {...press.handlers}
      style={{ ...BUTTON_RESET, display: "block", flex: "0 0 auto", width: grid ? "100%" : width, minWidth: 0, textAlign: "left", borderRadius: "var(--r-field)", ...press.style }}
    >
      <PlacePhoto
        src={staticMapUrl(area.points, grid ? GRID_MAP_W : width, TILE_H)}
        category="default"
        height={TILE_H}
        radius="var(--r-field)"
        style={{ background: "var(--bone-200)", boxShadow: "var(--sh-thumb)", overflow: "hidden" }}
      >
        <span
          aria-hidden="true"
          style={{
            position: "relative",
            display: "grid",
            justifyItems: "center",
            gap: "var(--sp-1)",
            maxWidth: "100%",
            padding: "0 var(--sp-5)",
            textAlign: "center",
            textShadow: HALO,
          }}
        >
          <span
            style={{
              maxWidth: "100%",
              fontFamily: "var(--font-display)",
              ...TITLE_3,
              fontWeight: "var(--fw-heavy)",
              letterSpacing: "var(--tr-title)",
              color: "var(--text-primary)",
              overflow: "hidden",
              textOverflow: "ellipsis",
              whiteSpace: "nowrap",
            }}
          >
            {area.name}
          </span>
          <span
            style={{
              fontFamily: "var(--font-text)",
              fontSize: "var(--fs-caption)",
              lineHeight: "var(--lh-caption)",
              fontWeight: "var(--fw-medium)",
              color: TEXT_SECONDARY_STRONG,
              whiteSpace: "nowrap",
            }}
          >
            {meta}
          </span>
        </span>
      </PlacePhoto>
    </button>
  );
}

/** The end of the rail when more neighbourhoods are saved than it shows: an empty slot that opens the rest. */
export function AllAreasTile({ label, onClick }: { label: string; onClick: () => void }) {
  const press = usePressable<HTMLButtonElement>();
  return (
    <button
      type="button"
      onClick={onClick}
      {...press.handlers}
      style={{
        ...BUTTON_RESET,
        flex: "0 0 auto",
        width: ALL_W,
        height: TILE_H,
        padding: "0 var(--sp-5)",
        borderRadius: "var(--r-field)",
        border: `${DASH}px dashed var(--grey-300)`,
        textAlign: "center",
        fontFamily: "var(--font-display)",
        fontSize: "var(--fs-caption)",
        lineHeight: "var(--lh-caption)",
        fontWeight: "var(--fw-bold)",
        letterSpacing: "var(--tr-tight)",
        color: TEXT_SECONDARY_STRONG,
        ...press.style,
      }}
    >
      {label}
    </button>
  );
}

/** Mapbox's own wording and links; not translated. */
const CREDITS = [
  { label: "© Mapbox", href: "https://www.mapbox.com/about/maps" },
  { label: "© OpenStreetMap", href: "https://www.openstreetmap.org/copyright" },
  { label: "Improve this map", href: "https://apps.mapbox.com/feedback/", strong: true },
];

/** The credit Mapbox requires near static maps, which do not carry their own. */
export function MapCredit() {
  return (
    <p
      style={{
        display: "flex",
        flexWrap: "wrap",
        gap: "var(--sp-3)",
        margin: 0,
        fontFamily: "var(--font-text)",
        fontSize: "var(--fs-nano)",
        lineHeight: "var(--lh-nano)",
        color: TEXT_SECONDARY_STRONG,
      }}
    >
      {CREDITS.map(({ label, href, strong }) => (
        <a key={href} href={href} target="_blank" rel="noreferrer" style={{ color: "inherit", textDecoration: "none", fontWeight: strong ? "var(--fw-bold)" : undefined }}>
          {label}
        </a>
      ))}
    </p>
  );
}
