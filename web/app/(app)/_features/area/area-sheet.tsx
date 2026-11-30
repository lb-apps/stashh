"use client";

import * as React from "react";
import { useT } from "@/lib/i18n/provider";
import { usePosition } from "@/lib/platform/location";
import { usePlaces } from "@/lib/stashh/queries";
import { sortNearYou } from "@/lib/stashh/selectors";
import { MapPlacesScreen } from "../map/map-places-screen";

/**
 * One neighbourhood, pushed from home, search or My places: the map framing
 * its places, and a sheet with its name, how many are saved there and the
 * places, nearest first. Every tile is in this neighbourhood, so a tile's
 * subtitle is its category alone.
 */
export function AreaSheet({ district }: { district: string }) {
  const t = useT();
  const origin = usePosition();
  const places = usePlaces().data;
  const inArea = React.useMemo(() => (places ? sortNearYou(places.filter((p) => p.district === district), origin) : null), [places, district, origin]);
  return <MapPlacesScreen title={district} places={inArea} empty={t.errors.notFound} entry="area" known="area" />;
}
