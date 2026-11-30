"use client";

import * as React from "react";
import { useCopy } from "@/lib/i18n/provider";
import { usePosition } from "@/lib/platform/location";
import { sortNearYou } from "@/lib/stashh/selectors";
import { homeCopy } from "../home/copy";
import { MapPlacesScreen } from "../map/map-places-screen";
import { useVisiblePlaces } from "../shell/use-visible-places";

/**
 * Near you on the map, pushed from home's "Show on map": every place the
 * filters leave, framed on the map, nearest first in the sheet — a
 * neighbourhood's page for wherever the reader is. The map's button brings it
 * back to them.
 */
export function NearbySheet() {
  const copy = useCopy(homeCopy);
  const origin = usePosition();
  const { places, isLoading } = useVisiblePlaces();
  const nearest = React.useMemo(() => (isLoading ? null : sortNearYou(places, origin)), [isLoading, places, origin]);
  return <MapPlacesScreen title={copy.nearYou} places={nearest} empty={copy.nothingMatches} entry="nearby" locate />;
}
