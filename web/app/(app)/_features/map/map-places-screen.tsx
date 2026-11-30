"use client";

import * as React from "react";
import { track } from "@/lib/analytics/analytics";
import type { PlaceEntry } from "@/lib/analytics/events";
import { DetentSheet, SheetHeader } from "@/lib/discovery/components/DetentSheet";
import { useBarOverContent, useScreenTopInset } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { useElementSize } from "@/lib/discovery/use-element-size";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import type { SavedPlace } from "@/lib/stashh/types";
import type { KnownFact } from "../places/place-meta";
import { PlaceGrid, QuietNote, SheetBody } from "../shell/sheet-parts";
import { useSheetNav } from "../shell/sheet-state";
import { mapCopy } from "./copy";
import { PlacesMap } from "./places-map";

/** The share of the screen the places cover when the page opens; the map frames its pins above it. */
const HALF = 0.5;

/**
 * Places on a pushed screen, laid out as Apple Maps holds a place: the live
 * map fills the screen under the floating back button, framing the places,
 * and a sheet half way up carries the title, how many there are and the
 * places themselves — home's tiles, two to a row, in the order given. Swiping
 * or scrolling the sheet up raises it over the map. A neighbourhood's page and
 * Near you are this screen.
 */
export function MapPlacesScreen({
  title,
  places,
  empty,
  entry,
  known,
  locate = false,
}: {
  title: string;
  /** In the order the tiles take; null while the library loads. */
  places: SavedPlace[] | null;
  /** What the sheet says when there are none. */
  empty: string;
  /** Where a tap on a tile is counted from. */
  entry: PlaceEntry;
  /** The fact every tile shares, left out of their subtitles. */
  known?: KnownFact;
  /** The map's button that brings it back to the reader. */
  locate?: boolean;
}) {
  const copy = useCopy(mapCopy);
  const locale = useIntlLocale();
  const { open } = useSheetNav();
  const topInset = useScreenTopInset();
  // The map runs under the bar: back sits on glass over it.
  useBarOverContent();
  const [screenRef, screen] = useElementSize<HTMLDivElement>();
  const mapLayer = React.useRef<HTMLDivElement>(null);

  const onMap = places?.some((p) => p.location) ?? false;
  const openPlace = (place: SavedPlace) => {
    track("place_viewed", { entry });
    open({ name: "place", placeId: place.id });
  };

  return (
    // The whole pushed screen, under its floating bar: this page does not scroll, its sheet does.
    <div ref={screenRef} style={{ position: "absolute", inset: 0, background: "var(--bone-200)" }}>
      {/* Isolated: Mapbox's controls carry their own z-index, which must not lift them over the sheet. */}
      <div ref={mapLayer} style={{ position: "absolute", inset: 0, isolation: "isolate" }}>
        {screen && places && onMap ? (
          <PlacesMap places={places} locate={locate} topInset={topInset} bottomInset={Math.round(screen.height * HALF)} />
        ) : null}
      </div>
      <DetentSheet
        aria-label={title}
        half={HALF}
        topInset={topInset}
        // Mapbox's logo and credit ride just above the sheet — up to its half height. Over that the map is
        // all but covered and they would sit behind the back button, so they stay under the sheet with it.
        onCoverChange={(covered) =>
          mapLayer.current?.style.setProperty("--map-controls-bottom", `${Math.min(covered, (screen?.height ?? 0) * HALF)}px`)
        }
      >
        <SheetHeader style={{ paddingBottom: "var(--sp-6)" }}>
          <h2 className="ds-title-2" style={{ margin: 0, fontWeight: "var(--fw-heavy)", overflowWrap: "anywhere" }}>
            {title}
          </h2>
          {places?.length ? (
            <span className="ds-micro" style={{ display: "block", marginTop: "var(--sp-2)", color: TEXT_SECONDARY_STRONG }}>
              {copy.places(formatCount(places.length, locale), places.length)}
            </span>
          ) : null}
        </SheetHeader>
        {places == null ? null : (
          <SheetBody>
            {places.length ? (
              <PlaceGrid places={places} onOpen={openPlace} known={known} />
            ) : (
              <QuietNote>{empty}</QuietNote>
            )}
          </SheetBody>
        )}
      </DetentSheet>
    </div>
  );
}
