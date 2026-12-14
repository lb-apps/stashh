import { afterEach, describe, expect, it, vi } from "vitest";
import { GooglePhotoMediaClient } from "../src/services/google/google-photo-media-client.js";
import { GooglePlacesClient } from "../src/services/google/google-places-client.js";
import { googleBillingMonth, type GoogleApiMeter, type GoogleSku } from "../src/services/google/usage.js";

function meter() {
  const counted: GoogleSku[] = [];
  const m: GoogleApiMeter = { count: (sku) => void counted.push(sku) };
  return { meter: m, counted };
}

const answer = (status: number, body: unknown = {}) =>
  vi.stubGlobal("fetch", vi.fn(async () => new Response(JSON.stringify(body), { status })));

describe("Google clients count each call Google answers under its SKU", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("names the SKU Google bills: Pro searches, Pro and Enterprise details, free photo lists, photos", async () => {
    const { meter: m, counted } = meter();
    const places = new GooglePlacesClient("key", m);
    const media = new GooglePhotoMediaClient("key", m);
    answer(200, { places: [], id: "g-1", photos: [], photoUri: "https://photo" });

    await places.searchText("Baylan Kadıköy");
    await places.searchNearby({ center: { latitude: 40.99, longitude: 29.02 }, radiusMeters: 50, includedTypes: ["cafe"] });
    await places.getPlaceBasics("g-1");
    await places.getPlaceDetails("g-1");
    await places.getPlacePhotos("g-1");
    await media.resolvePhotoUri("places/g-1/photos/a");

    expect(counted).toEqual([
      "text_search_pro",
      "nearby_search_pro",
      "place_details_pro",
      "place_details_enterprise",
      "place_details_ids_only",
      "place_details_photos",
    ]);
  });

  it("counts only answers with data: not a NOT_FOUND, not a failed call", async () => {
    const { meter: m, counted } = meter();
    const places = new GooglePlacesClient("key", m);

    answer(404, { error: { status: "NOT_FOUND" } });
    expect((await places.getPlaceBasics("g-gone")).status).toBe("not_found");
    answer(500, { error: { status: "INTERNAL" } });
    expect((await places.getPlaceBasics("g-1")).status).toBe("failed");
    expect(await places.searchText("Baylan")).toEqual([]);
    expect(await new GooglePhotoMediaClient("key", m).resolvePhotoUri("places/g-1/photos/a")).toBeNull();

    expect(counted).toEqual([]);
  });

  it("does not count a reserved call again", async () => {
    const { meter: m, counted } = meter();
    answer(200, { id: "g-1", photoUri: "https://photo" });

    await new GooglePlacesClient("key", m).getPlaceDetails("g-1", { reserved: true });
    await new GooglePlacesClient("key", m).getPlaceBasics("g-1", { reserved: true });
    await new GooglePhotoMediaClient("key", m).resolvePhotoUri("places/g-1/photos/a", 800, { reserved: true });

    expect(counted).toEqual([]);
  });
});

describe("googleBillingMonth", () => {
  it("is the calendar month in US Pacific time, when Google's free usage resets", () => {
    expect(googleBillingMonth(new Date("2026-12-01T07:59:00Z"))).toBe("2026-11");
    expect(googleBillingMonth(new Date("2026-12-01T08:00:00Z"))).toBe("2026-12");
    // Summer time: midnight Pacific is 07:00 UTC.
    expect(googleBillingMonth(new Date("2027-07-01T06:59:00Z"))).toBe("2027-06");
    expect(googleBillingMonth(new Date("2027-07-01T07:00:00Z"))).toBe("2027-07");
  });
});
