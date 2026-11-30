"use client";

import * as React from "react";
import dynamic from "next/dynamic";
import { Navigation } from "lucide-react";
import { track } from "@/lib/analytics/analytics";
import { GlassButton } from "@/lib/discovery/components/Glass";
import { Glyph } from "@/lib/discovery/components/Glyph";
import { GlassProvider } from "@/lib/discovery/glass";
import { useLiquidGlass } from "@/lib/discovery/liquid-glass/use-liquid-glass";
import { useCopy } from "@/lib/i18n/provider";
import { useLocation } from "@/lib/platform/location";
import type { SavedPlace } from "@/lib/stashh/types";
import { useSheetNav } from "../shell/sheet-state";
import { mapCopy } from "./copy";
import type { MapHandle } from "./map-view";

// The map and its WebGL code load only when a screen with a map opens.
const MapView = dynamic(() => import("./map-view").then((m) => m.MapView), { ssr: false });

/**
 * A live map over the whole screen: the places given as pins, the camera
 * framing them between a floating bar (`topInset`) and a sheet (`bottomInset`)
 * as it opens, a tap on a pin opens the place. With `locate`, a glass button in
 * the bar's row, across from the back button, brings the map back to the
 * reader. Mapbox's logo and credit stay on it. Without WebGL it steps aside.
 */
export function PlacesMap({
  places,
  locate = false,
  topInset = 0,
  bottomInset = 0,
}: {
  places: SavedPlace[];
  locate?: boolean;
  topInset?: number;
  bottomInset?: number;
}) {
  const copy = useCopy(mapCopy);
  const { open } = useSheetNav();
  const location = useLocation();
  const { glass, registry, onBackdropReady, onBackdropLost } = useLiquidGlass();
  const mapRef = React.useRef<MapHandle>(null);
  const [unavailable, setUnavailable] = React.useState(false);

  if (unavailable) return null;
  const position = location.state.status === "granted" ? location.state.position : null;
  const recenter = async () => {
    const point = position ?? (await location.locate());
    if (point) mapRef.current?.centre(point);
  };

  return (
    <div style={{ position: "absolute", inset: 0, overflow: "hidden", background: "var(--bone-200)" }}>
      <MapView
        ref={mapRef}
        places={places}
        selectedId={null}
        onSelect={(placeId) => {
          if (!placeId) return;
          track("place_viewed", { entry: "map_pin" });
          open({ name: "place", placeId });
        }}
        dropping={[]}
        onDropped={() => {}}
        bottomInset={bottomInset}
        topInset={topInset}
        userLocation={position}
        glass={glass}
        onGlassReady={onBackdropReady}
        onGlassLost={onBackdropLost}
        onUnavailable={() => {
          onBackdropLost();
          setUnavailable(true);
        }}
      />
      {locate ? (
        <GlassProvider value={registry}>
          <GlassButton
            shape="circle"
            label={copy.recenter}
            onClick={() => void recenter()}
            // Where a bar item sits: the navigation bar's own top and side padding, under the safe area.
            style={{ position: "absolute", top: "calc(env(safe-area-inset-top) + var(--sp-5))", right: "var(--sp-7)" }}
          >
            <Glyph icon={Navigation} fill="currentColor" />
          </GlassButton>
        </GlassProvider>
      ) : null}
    </div>
  );
}
