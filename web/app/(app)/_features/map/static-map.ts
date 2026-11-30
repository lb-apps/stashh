import { publicEnv } from "@/lib/env";
import type { LatLng } from "@/lib/stashh/types";

/**
 * Mapbox Standard with every label, icon and 3D model off — the account's style
 * in Mapbox Studio (lbapps, "Stashh area tiles"). The Static Images API ignores
 * Standard's settings in a request, so they are set in the style itself.
 */
const STYLE = "lbapps/cmx1vaxa900yf01r8gqbehzex";
/** Street level: enough of the grid to read as the neighbourhood. */
const ZOOM = 14;
/** Four decimals is about 11 m: finer only changes the URL, and so misses the browser cache. */
const COORDINATE_DIGITS = 4;
/** A point further from the middle than this many times the typical distance is a stray: it does not move the centre. */
const STRAY = 3;

function median(values: number[]): number {
  const sorted = [...values].sort((a, b) => a - b);
  const middle = sorted.length >> 1;
  return sorted.length % 2 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}

/**
 * The middle of where the points gather. One far out — a place filed under the
 * wrong district — would otherwise pull the map off the rest; at least half
 * the points always count.
 */
function middleOf(points: LatLng[]): LatLng {
  const lat = median(points.map((p) => p.latitude));
  const lng = median(points.map((p) => p.longitude));
  const distance = points.map((p) => Math.hypot(p.latitude - lat, p.longitude - lng));
  const limit = STRAY * median(distance);
  const kept = points.filter((_, index) => distance[index] <= limit);
  const span = (values: number[]) => (Math.min(...values) + Math.max(...values)) / 2;
  return { latitude: span(kept.map((p) => p.latitude)), longitude: span(kept.map((p) => p.longitude)) };
}

/**
 * A map of where some places are, as a plain image — for thumbnails, where a
 * live map would cost a WebGL context each: street level, centred on the
 * middle of the places. The credit is not burned into the image: whoever
 * shows one shows `MapCredit`.
 */
export function staticMapUrl(points: LatLng[], width: number, height: number): string {
  const centre = middleOf(points);
  const position = `${centre.longitude.toFixed(COORDINATE_DIGITS)},${centre.latitude.toFixed(COORDINATE_DIGITS)},${ZOOM}`;
  const query = new URLSearchParams({ attribution: "false", logo: "false", access_token: publicEnv.mapboxToken });
  return `https://api.mapbox.com/styles/v1/${STYLE}/static/${position}/${width}x${height}@2x?${query}`;
}
