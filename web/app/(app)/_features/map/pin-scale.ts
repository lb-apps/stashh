import type { ExpressionSpecification } from "mapbox-gl";

/**
 * How big a pin is at each zoom: at most four fifths of the drawn pin at street
 * level, so close in the pins leave the streets readable, and shrinking toward a
 * whole city and beyond, so a city's worth of pins doesn't pile into one blot.
 * The one curve every pin on every map follows — GL pins through
 * `PIN_SIZE_BY_ZOOM`, DOM pins through `pinScaleAt`. Linear between the stops,
 * held past the ends.
 */
const STOPS: ReadonlyArray<readonly [zoom: number, scale: number]> = [
  [9, 0.4],
  [12, 0.65],
  [15, 0.8],
];

/** The curve as a Mapbox `icon-size` expression. */
export const PIN_SIZE_BY_ZOOM: ExpressionSpecification = ["interpolate", ["linear"], ["zoom"], ...STOPS.flat()];

/** The curve at one zoom, for pins drawn in the DOM. */
export function pinScaleAt(zoom: number): number {
  const [firstZoom, firstScale] = STOPS[0];
  if (zoom <= firstZoom) return firstScale;
  for (let i = 1; i < STOPS.length; i++) {
    const [z1, s1] = STOPS[i];
    if (zoom <= z1) {
      const [z0, s0] = STOPS[i - 1];
      return s0 + ((zoom - z0) / (z1 - z0)) * (s1 - s0);
    }
  }
  return STOPS[STOPS.length - 1][1];
}
