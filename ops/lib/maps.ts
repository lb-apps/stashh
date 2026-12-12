/**
 * A Google Maps link to a place: its stored Maps URL when there is one, else a search pinned to its
 * place id, which falls back to the name when Google no longer knows the id.
 */
export function googleMapsUrl(name: string, googlePlaceId: string, mapsUri?: string | null): string {
  return mapsUri ?? `https://www.google.com/maps/search/?${new URLSearchParams({ api: "1", query: name, query_place_id: googlePlaceId })}`;
}
