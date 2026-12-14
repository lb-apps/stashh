import express from "express";
import type { AddressInfo } from "node:net";
import { afterAll, beforeAll, describe, expect, it, vi } from "vitest";
import { rootLogger } from "../src/lib/logger.js";
import { createServiceAuth } from "../src/middleware/serviceAuth.js";
import { partnerRouter } from "../src/modules/partner/routes.js";
import { PartnerPlacesService } from "../src/modules/partner/service.js";
import { partnerPlacesQuerySchema } from "../src/modules/partner/types.js";
import type { KeptPhoto } from "../src/modules/places/photos.js";
import type { BrowsedPlaceRow, PlaceRow } from "../src/modules/places/repository.js";
import type { GoogleSku } from "../src/services/google/usage.js";

const ID_1 = "11111111-1111-4111-8111-111111111111";
const ID_2 = "22222222-2222-4222-8222-222222222222";
const UNKNOWN = "99999999-9999-4999-8999-999999999999";

function place(id: string, name: string): PlaceRow {
  return {
    id,
    google_place_id: `g-${name}`,
    name,
    address: "Muvakkithane Cd. 9/A, Kadıköy, İstanbul",
    short_formatted_address: "Muvakkithane Cd. 9/A, Kadıköy",
    city: "İstanbul",
    district: "Kadıköy",
    country: "Türkiye",
    location: { latitude: 40.99, longitude: 29.02 },
    category: "cafe",
    types: ["cafe", "food"],
    rating: 4.3,
    rating_count: 5214,
    price_level: 2,
    business_status: "operational",
    opening_hours: [{ open: { day: 1, hour: 8, minute: 0 }, close: { day: 1, hour: 22, minute: 0 } }],
    utc_offset_minutes: 180,
    google_maps_uri: "https://maps.google.com/?cid=1",
    website_url: "https://example.com",
    phone_number: "+90 216 000 00 00",
    instagram_username: "baylan",
    thumbnail_url: "https://storage/place-thumbnails/x.jpg",
    recommendations: [{ kind: "dish", summary: "Try the Kup Griye" }],
    menu_url: null,
    geo_location: null,
    created_at: "2026-11-01T00:00:00Z",
    updated_at: "2026-11-01T00:00:00Z",
    google_basics_refreshed_at: "2026-12-01T00:00:00Z",
    google_details_refreshed_at: "2026-11-20T00:00:00Z",
    google_refresh_claimed_at: null,
    google_missing_at: null,
    google_moved_place_id: null,
  } as PlaceRow;
}

function kept(placeId: string, position: number): KeptPhoto {
  return {
    place_id: placeId,
    fingerprint: `f${position}`,
    position,
    storage_path: `${placeId}/f${position}.jpg`,
    width: 1600,
    height: 1200,
    author_name: "Guest",
    author_uri: "https://maps.google.com/maps/contrib/1",
    from_venue: position === 0,
    google_maps_uri: "https://maps.google.com/photo",
    stored_at: "2026-12-12T00:00:00Z",
    url: `https://storage/place-photos/${placeId}/f${position}.jpg`,
  };
}

function setup({ photoLimit = 10, now = () => new Date("2026-12-14T12:00:00Z") } = {}) {
  const rows = [place(ID_1, "Baylan"), place(ID_2, "Küff")];
  let left = photoLimit;
  const repo = {
    getPlacesByIds: vi.fn(async (ids: string[]) => rows.filter((row) => ids.includes(row.id)).reverse()),
    browsePlaces: vi.fn(async (_params: unknown): Promise<BrowsedPlaceRow[]> => []),
    reserveGoogleApiCalls: vi.fn(async (_sku: GoogleSku, wanted: number, _monthlyLimit: number) => {
      const granted = Math.min(wanted, left);
      left -= granted;
      return granted;
    }),
  };
  const refresher = { refreshForPartner: vi.fn() };
  const filled: string[] = [];
  const photos = {
    keptOf: vi.fn(async (ids: string[]) => new Map(ids.filter((id) => id === ID_1).map((id) => [id, [kept(id, 0), kept(id, 1)]]))),
    // Each place is missing 3 photos.
    fill: vi.fn(async (target: { id: string }, reserve: (wanted: number) => Promise<number>) => {
      filled.push(target.id);
      return reserve(3);
    }),
  };
  const service = new PartnerPlacesService(repo, refresher, photos, photoLimit, rootLogger, now);
  return { service, repo, refresher, photos, filled };
}

describe("PartnerPlacesService.getPlaces", () => {
  it("returns the places in the order asked, once each, leaving unknown ids out", async () => {
    const { service } = setup();
    const items = await service.getPlaces([ID_2, UNKNOWN, ID_1, ID_2]);
    expect(items.map((item) => item.id)).toEqual([ID_2, ID_1]);
  });

  it("carries raw place data, the place's tips and stored photo URLs, never a live Google photo", async () => {
    const { service } = setup();
    const [baylan] = await service.getPlaces([ID_1]);

    expect(baylan).toMatchObject({
      name: "Baylan",
      category_group: "coffee",
      rating: 4.3,
      rating_count: 5214,
      business_status: "operational",
      utc_offset_minutes: 180,
      google_details_refreshed_at: "2026-11-20T00:00:00Z",
    });
    expect(baylan!.photos).toEqual([
      { url: `https://storage/place-photos/${ID_1}/f0.jpg`, width: 1600, height: 1200, author_name: "Guest", author_uri: "https://maps.google.com/maps/contrib/1", from_venue: true },
      expect.objectContaining({ url: `https://storage/place-photos/${ID_1}/f1.jpg` }),
    ]);
    expect(baylan!.tips).toEqual([{ summary: "Try the Kup Griye", kind: "dish" }]);
    expect(baylan).not.toHaveProperty("recommendations");
    expect(baylan).not.toHaveProperty("thumbnail_url");
  });

  it("refreshes the places found, behind the response", async () => {
    const { service, refresher } = setup();
    await service.getPlaces([ID_1, UNKNOWN]);
    expect(refresher.refreshForPartner).toHaveBeenCalledWith([ID_1]);
  });

  it("fills each place's photos in turn and stops when the month's photo limit is reached", async () => {
    const { service, filled, repo } = setup({ photoLimit: 4 });
    await service.getPlaces([ID_1, ID_2, ID_1]);
    await vi.waitFor(() => expect(repo.reserveGoogleApiCalls).toHaveBeenCalledTimes(2));

    // Baylan takes 3 of the 4 calls, Küff gets 1 of its 3: the limit is reached, nothing more is asked.
    expect(filled).toEqual([ID_1, ID_2]);
    expect(repo.reserveGoogleApiCalls.mock.calls.map(([sku, wanted, limit]) => [sku, wanted, limit])).toEqual([
      ["place_details_photos", 3, 4],
      ["place_details_photos", 3, 4],
    ]);
    expect(await Promise.all(repo.reserveGoogleApiCalls.mock.results.map((result) => result.value))).toEqual([3, 1]);
  });

  it("once the limit is reached, starts no fill (and lists no photos) until Google's next month", async () => {
    let now = new Date("2026-12-14T12:00:00Z");
    const { service, photos } = setup({ photoLimit: 2, now: () => now });
    await service.getPlaces([ID_1]);
    await vi.waitFor(() => expect(photos.fill).toHaveBeenCalledTimes(1));
    await new Promise((resolve) => setTimeout(resolve, 0));

    // Later in December: the photo limit was reached, so the fill does not start.
    now = new Date("2026-12-31T23:00:00Z");
    await service.getPlaces([ID_2]);
    await new Promise((resolve) => setTimeout(resolve, 0));
    expect(photos.fill).toHaveBeenCalledTimes(1);

    // 1 January 09:00 UTC is 01:00 in US Pacific time: Google's January has begun.
    now = new Date("2027-01-01T09:00:00Z");
    await service.getPlaces([ID_2]);
    await vi.waitFor(() => expect(photos.fill).toHaveBeenCalledTimes(2));
  });

  it("runs one photo fill at a time, so no photo is bought twice", async () => {
    const { service, photos } = setup();
    let release: () => void = () => {};
    photos.fill.mockImplementationOnce(() => new Promise<number>((resolve) => (release = () => resolve(0))));

    await service.getPlaces([ID_1]);
    await service.getPlaces([ID_1]);
    await vi.waitFor(() => expect(photos.fill).toHaveBeenCalledTimes(1));
    release();
    await vi.waitFor(() => expect(photos.fill).toHaveBeenCalledTimes(1));
  });

  it("with a photo limit of 0, fills nothing", async () => {
    const { service, photos } = setup({ photoLimit: 0 });
    await service.getPlaces([ID_1]);
    await new Promise((resolve) => setTimeout(resolve, 0));
    expect(photos.fill).not.toHaveBeenCalled();
  });
});

describe("PartnerPlacesService.browse", () => {
  const browsed = (n: number): BrowsedPlaceRow => ({
    id: `id-${n}`,
    name: `Place ${n}`,
    category: "bar",
    types: ["bar"],
    location: { latitude: 40.99, longitude: 29.02 },
    rating: 4.2,
    rating_count: 2008,
    business_status: "operational",
    saves: 3,
    distance_m: 412.6,
  });

  it("pages through the rows, one more asked to know whether more follow", async () => {
    const { service, repo } = setup();
    repo.browsePlaces.mockResolvedValueOnce([browsed(1), browsed(2), browsed(3)]);

    const result = await service.browse({ latitude: 40.99, longitude: 29.02, radius_m: 1500, category: ["bar"], sort: "saves", limit: 2 });

    expect(repo.browsePlaces).toHaveBeenCalledWith({ latitude: 40.99, longitude: 29.02, radiusM: 1500, categories: ["bar"], sort: "saves", limit: 3, offset: 0 });
    expect(result.data).toEqual([
      expect.objectContaining({ id: "id-1", category_group: "bar", saves: 3, distance_m: 413 }),
      expect.objectContaining({ id: "id-2" }),
    ]);
    expect(result.pagination).toMatchObject({ limit: 2, has_more: true, next_cursor: expect.any(String) });
  });

  it("never refreshes or fetches photos", async () => {
    const { service, refresher, photos } = setup();
    await service.browse({ latitude: 40.99, longitude: 29.02, radius_m: 1500, category: [], sort: "nearest", limit: 50 });
    expect(refresher.refreshForPartner).not.toHaveBeenCalled();
    expect(photos.keptOf).not.toHaveBeenCalled();
    expect(photos.fill).not.toHaveBeenCalled();
  });
});

describe("GET /partner/v1/places query", () => {
  it("takes comma-separated ids, trimmed, at most 50", () => {
    expect(partnerPlacesQuerySchema.parse({ ids: `${ID_1}, ${ID_2},` }).ids).toEqual([ID_1, ID_2]);
    expect(partnerPlacesQuerySchema.safeParse({ ids: "not-a-uuid" }).success).toBe(false);
    expect(partnerPlacesQuerySchema.safeParse({ ids: Array(51).fill(ID_1).join(",") }).success).toBe(false);
    expect(partnerPlacesQuerySchema.safeParse({}).success).toBe(false);
  });
});

describe("/partner/v1 behind the partner token", () => {
  const PARTNER = "p".repeat(40);
  const INTERNAL = "i".repeat(40);
  let base = "";
  let close: () => void = () => {};

  beforeAll(async () => {
    const app = express();
    app.use("/partner/v1", createServiceAuth([PARTNER]), partnerRouter);
    app.use("/internal/v1", createServiceAuth([INTERNAL]), (_req, res) => {
      res.status(204).end();
    });
    const server = app.listen(0);
    await new Promise((resolve) => server.once("listening", resolve));
    base = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
    close = () => server.close();
  });
  afterAll(() => close());

  const get = (path: string, token?: string) =>
    fetch(`${base}${path}`, { headers: token ? { authorization: `Bearer ${token}` } : {} }).then((res) => res.status);

  it("refuses a request without the token, or with the internal one", async () => {
    expect(await get(`/partner/v1/places?ids=${ID_1}`)).toBe(401);
    expect(await get(`/partner/v1/places?ids=${ID_1}`, INTERNAL)).toBe(401);
    expect(await get("/partner/v1/places/browse?latitude=40.99&longitude=29.02")).toBe(401);
  });

  it("does not open the internal API with the partner token", async () => {
    expect(await get("/internal/v1/anything", PARTNER)).toBe(401);
  });

  it("lets the token through to the query checks", async () => {
    expect(await get("/partner/v1/places?ids=nope", PARTNER)).toBe(400);
    expect(await get("/partner/v1/places/browse?latitude=200&longitude=29.02", PARTNER)).toBe(400);
  });
});
