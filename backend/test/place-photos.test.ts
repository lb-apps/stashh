import { describe, expect, it } from "vitest";
import { rootLogger } from "../src/lib/logger.js";
import {
  PlacePhotos,
  isVenueAuthor,
  photoFingerprint,
  pickPlacePhotos,
  type PickedPhoto,
  type PlacePhotoStore,
} from "../src/modules/places/photos.js";
import type { PlacePhotoRow } from "../src/modules/places/repository.js";
import type { IGooglePlacesClient } from "../src/services/google/google-places-client.js";
import type { IGooglePhotoMediaClient } from "../src/services/google/google-photo-media-client.js";
import type { GooglePhotoV1 } from "../src/services/google/types.js";

const PLACE = { id: "place-1", google_place_id: "g-1", name: "Tersane İstanbul" };

function photo(n: number, { author = `Guest ${n}`, width = 1600, height = 1200 } = {}): GooglePhotoV1 {
  return {
    // Google's photo names change from one answer to the next.
    name: `places/g-1/photos/${n}-${Math.random().toString(36).slice(2)}`,
    widthPx: width,
    heightPx: height,
    googleMapsUri: `https://www.google.com/maps/place//data=!3m4!1e2!3m2!1sPHOTO${n}!2e10`,
    authorAttributions: [{ displayName: author, uri: `https://maps.google.com/maps/contrib/${author.length}` }],
  };
}

const flush = () => new Promise((resolve) => setTimeout(resolve, 0));

describe("isVenueAuthor", () => {
  it("matches the place's own name, whatever the case, accents or punctuation", () => {
    expect(isVenueAuthor("Tersane İstanbul", "Tersane İstanbul")).toBe(true);
    expect(isVenueAuthor("TERSANE ISTANBUL", "Tersane İstanbul")).toBe(true);
    expect(isVenueAuthor("tersane-istanbul", "Tersane İstanbul")).toBe(true);
    expect(isVenueAuthor("Kronotrop Coffee", "KronotropCoffee")).toBe(true);
  });

  it("matches when one name is the other followed by more words", () => {
    expect(isVenueAuthor("Tersane", "Tersane İstanbul")).toBe(true);
    expect(isVenueAuthor("Tersane İstanbul Official", "Tersane İstanbul")).toBe(true);
  });

  it("does not match part of a word, a different name or a name under 4 letters", () => {
    expect(isVenueAuthor("Tersanem", "Tersane İstanbul")).toBe(false);
    expect(isVenueAuthor("Ayşe Yılmaz", "Tersane İstanbul")).toBe(false);
    expect(isVenueAuthor("Ali", "Ali Usta Dondurma")).toBe(false);
    expect(isVenueAuthor(null, "Tersane İstanbul")).toBe(false);
  });

  it("works in any script", () => {
    expect(isVenueAuthor("Кофемания", "Кофемания Арбат")).toBe(true);
    expect(isVenueAuthor("カフェ ドゥ ルポ", "カフェ ドゥ ルポ")).toBe(true);
  });
});

describe("photoFingerprint", () => {
  it("names a photo by its Google Maps link, not by its expiring name", () => {
    expect(photoFingerprint(photo(1))).toBe(photoFingerprint(photo(1)));
    expect(photoFingerprint(photo(1))).not.toBe(photoFingerprint(photo(2)));
  });

  it("tells apart two photos the same author took at the same size", () => {
    const a = photo(1, { author: "Venue" });
    const b = photo(2, { author: "Venue" });
    expect(photoFingerprint(a)).not.toBe(photoFingerprint(b));
  });

  it("falls back to the author's link and the size without a Maps link", () => {
    const { googleMapsUri: _uri, ...bare } = photo(1);
    expect(photoFingerprint(bare)).toBe(photoFingerprint({ ...bare, name: "another name" }));
    expect(photoFingerprint(bare)).not.toBe(photoFingerprint({ ...bare, widthPx: 100 }));
  });
});

describe("pickPlacePhotos", () => {
  it("puts the venue's own photos first, then the rest, each in Google's order; soft ones last", () => {
    const photos = [
      photo(1),
      photo(2, { author: "Tersane İstanbul", width: 400, height: 300 }),
      photo(3, { author: "Tersane İstanbul" }),
      photo(4, { width: 640, height: 480 }),
      photo(5),
      photo(6, { author: "Tersane" }),
    ];
    const order = pickPlacePhotos(photos, PLACE.name, 8).map((picked) => picked.googleMapsUri?.match(/PHOTO(\d)/)?.[1]);
    expect(order).toEqual(["3", "6", "1", "5", "2", "4"]);
  });

  it("keeps at most `max`, once each, with what a credit needs", () => {
    const photos = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map((n) => photo(n));
    const picked = pickPlacePhotos([...photos, photos[0]!], PLACE.name, 8);

    expect(picked).toHaveLength(8);
    expect(new Set(picked.map((p) => p.fingerprint)).size).toBe(8);
    expect(picked[0]).toMatchObject({ width: 1600, height: 1200, authorName: "Guest 1", fromVenue: false });
    expect(picked[0]!.authorUri).toMatch(/^https:\/\/maps\.google\.com/);
  });
});

/** Kept photos in memory. */
class FakeStore implements PlacePhotoStore {
  rows: PlacePhotoRow[] = [];
  saved: Array<{ position: number; sourceUri: string }> = [];
  removed: string[] = [];
  failList = false;
  failSave = false;

  async list(placeId: string) {
    if (this.failList) throw new Error("connection reset");
    return this.rows.filter((row) => row.place_id === placeId).sort((a, b) => a.position - b.position);
  }
  async listOf(placeIds: string[]) {
    return this.rows.filter((row) => placeIds.includes(row.place_id)).sort((a, b) => a.position - b.position);
  }
  url(row: PlacePhotoRow) {
    return `https://storage/place-photos/${row.storage_path}`;
  }
  async save(placeId: string, picked: PickedPhoto, position: number, sourceUri: string) {
    if (this.failSave) throw new Error("bucket not found");
    this.saved.push({ position, sourceUri });
    this.rows.push({
      place_id: placeId,
      fingerprint: picked.fingerprint,
      position,
      storage_path: `${placeId}/${picked.fingerprint}.jpg`,
      width: picked.width,
      height: picked.height,
      author_name: picked.authorName,
      author_uri: picked.authorUri,
      from_venue: picked.fromVenue,
      google_maps_uri: picked.googleMapsUri,
      stored_at: "2026-12-12T00:00:00Z",
    });
  }
  async reposition(placeId: string, fingerprint: string, position: number) {
    const row = this.rows.find((r) => r.place_id === placeId && r.fingerprint === fingerprint);
    if (row) row.position = position;
  }
  async remove(placeId: string, rows: PlacePhotoRow[]) {
    this.removed.push(...rows.map((row) => row.fingerprint));
    this.rows = this.rows.filter((row) => row.place_id !== placeId || !rows.some((r) => r.fingerprint === row.fingerprint));
  }
}

function setup(listed: () => GooglePhotoV1[] | null, store: FakeStore | null = new FakeStore()) {
  const resolved: Array<{ name: string; width: number }> = [];
  const google = { getPlacePhotos: async () => listed() } as unknown as IGooglePlacesClient;
  const media = {
    resolvePhotoUri: async (name: string, width: number) => (resolved.push({ name, width }), `https://lh3/${name.split("/").at(-1)}=w${width}`),
  } as unknown as IGooglePhotoMediaClient;
  return { resolved, store, photos: new PlacePhotos(google, media, store, 8, rootLogger) };
}

describe("PlacePhotos.page", () => {
  it("fetches a photo the first time it is shown, returns it at once and keeps it behind", async () => {
    const list = [photo(1), photo(2), photo(3)];
    const { photos, resolved, store } = setup(() => list);

    const first = await photos.page(PLACE, 0, 2, 800);
    expect(first.total).toBe(3);
    expect(first.urls).toHaveLength(2);
    expect(first.urls[0]).toMatch(/^https:\/\/lh3\//);
    expect(resolved).toHaveLength(2);

    await flush();
    expect(store!.saved.map((s) => s.position)).toEqual([0, 1]);
    expect(store!.saved.map((s) => s.sourceUri)).toEqual(first.urls);
  });

  it("serves a kept photo from storage and makes no photo call", async () => {
    const list = [photo(1), photo(2), photo(3)];
    const { photos, resolved } = setup(() => list.map((p) => ({ ...p, name: `${p.name}-again` })));
    await photos.page(PLACE, 0, 2, 800);
    await flush();
    resolved.length = 0;

    const again = await photos.page(PLACE, 0, 2, 800);
    expect(again.urls.every((url) => url.startsWith("https://storage/place-photos/place-1/"))).toBe(true);
    expect(resolved).toEqual([]);

    const next = await photos.page(PLACE, 2, 2, 800);
    expect(next.urls).toHaveLength(1);
    expect(resolved).toHaveLength(1);
  });

  it("keeps only photos fetched at the stored width", async () => {
    const { photos, store } = setup(() => [photo(1)]);
    await photos.page(PLACE, 0, 1, 1200);
    await flush();
    expect(store!.saved).toEqual([]);
  });

  it("returns a photo live when it cannot be kept, and fetches it again next time", async () => {
    const store = new FakeStore();
    store.failSave = true;
    const { photos, resolved } = setup(() => [photo(1)], store);

    expect((await photos.page(PLACE, 0, 1, 800)).urls).toHaveLength(1);
    await flush();
    expect((await photos.page(PLACE, 0, 1, 800)).urls).toHaveLength(1);
    expect(resolved).toHaveLength(2);
  });

  it("serves everything live when the kept photos cannot be read", async () => {
    const store = new FakeStore();
    store.failList = true;
    const { photos, resolved } = setup(() => [photo(1), photo(2)], store);

    expect((await photos.page(PLACE, 0, 2, 800)).urls).toHaveLength(2);
    expect(resolved).toHaveLength(2);
  });

  it("without a store, behaves as before: live photos, nothing kept", async () => {
    const { photos, resolved } = setup(() => [photo(1), photo(2)], null);
    expect(await photos.page(PLACE, 0, 2, 800)).toMatchObject({ total: 2 });
    expect(resolved).toHaveLength(2);
  });

  it("serves the kept photos in order when Google's list does not come", async () => {
    let list: GooglePhotoV1[] | null = [photo(1), photo(2)];
    const { photos, resolved } = setup(() => list);
    await photos.page(PLACE, 0, 2, 800);
    await flush();
    resolved.length = 0;
    list = null;

    const fallback = await photos.page(PLACE, 0, 2, 800);
    expect(fallback.total).toBe(2);
    expect(fallback.urls.every((url) => url.startsWith("https://storage/"))).toBe(true);
    expect(resolved).toEqual([]);
  });

  it("leads with the venue's own photos", async () => {
    const { photos, resolved } = setup(() => [photo(1), photo(2), photo(3, { author: "Tersane İstanbul" })]);
    await photos.page(PLACE, 0, 1, 800);
    expect(resolved[0]!.name).toMatch(/photos\/3-/);
  });
});

describe("PlacePhotos.keepInStep", () => {
  it("deletes kept photos that left the pick and moves the rest to their new places", async () => {
    let list = [photo(1), photo(2), photo(3)];
    const { photos, store } = setup(() => list);
    await photos.page(PLACE, 0, 3, 800);
    await flush();
    const [one, two, three] = list.map(photoFingerprint);

    // Google now lists the venue's photo first and has dropped photo 2.
    list = [photo(4, { author: "Tersane İstanbul" }), photo(3), photo(1)];
    await photos.keepInStep(PLACE.id, PLACE.name, list);

    expect(store!.removed).toEqual([two]);
    const positions = Object.fromEntries(store!.rows.map((row) => [row.fingerprint, row.position]));
    expect(positions).toEqual({ [three!]: 1, [one!]: 2 });
  });

  it("deletes every kept photo when Google has none now", async () => {
    const { photos, store } = setup(() => [photo(1)]);
    await photos.page(PLACE, 0, 1, 800);
    await flush();

    await photos.keepInStep(PLACE.id, PLACE.name, []);
    expect(store!.rows).toEqual([]);
  });

  it("never throws", async () => {
    const store = new FakeStore();
    store.failList = true;
    const { photos } = setup(() => [], store);
    await expect(photos.keepInStep(PLACE.id, PLACE.name, [photo(1)])).resolves.toBeUndefined();
  });
});

describe("PlacePhotos.fill", () => {
  /** Grants up to `budget` calls in all, like the daily budget; records each ask. */
  function budget(left: number) {
    const asked: number[] = [];
    const reserve = async (wanted: number) => {
      asked.push(wanted);
      const granted = Math.min(wanted, left);
      left -= granted;
      return granted;
    };
    return { asked, reserve };
  }

  it("keeps every photo the place shows, at the stored width and in pick order, asking once for them all", async () => {
    const list = [photo(1), photo(2, { author: "Tersane İstanbul" }), photo(3)];
    const { photos, store, resolved } = setup(() => list);
    const { asked, reserve } = budget(10);

    expect(await photos.fill(PLACE, reserve)).toBe(3);

    expect(asked).toEqual([3]);
    expect(resolved.every((call) => call.width === 800)).toBe(true);
    const positions = Object.fromEntries(store!.rows.map((row) => [row.fingerprint, row.position]));
    expect(positions).toEqual({ [photoFingerprint(list[1]!)]: 0, [photoFingerprint(list[0]!)]: 1, [photoFingerprint(list[2]!)]: 2 });
  });

  it("buys only the photos not kept yet", async () => {
    const list = [photo(1), photo(2), photo(3)];
    const { photos, store, resolved } = setup(() => list);
    await photos.page(PLACE, 0, 1, 800);
    await flush();
    resolved.length = 0;
    const { asked, reserve } = budget(10);

    expect(await photos.fill(PLACE, reserve)).toBe(2);
    expect(asked).toEqual([2]);
    expect(resolved).toHaveLength(2);
    expect(store!.rows).toHaveLength(3);
  });

  it("keeps no more than the budget grants", async () => {
    const { photos, store, resolved } = setup(() => [photo(1), photo(2), photo(3)]);
    expect(await photos.fill(PLACE, budget(2).reserve)).toBe(2);
    expect(resolved).toHaveLength(2);
    expect(store!.rows.map((row) => row.position)).toEqual([0, 1]);
  });

  it("asks the budget for nothing when every photo is kept", async () => {
    const { photos } = setup(() => [photo(1)]);
    await photos.fill(PLACE, budget(10).reserve);
    const { asked, reserve } = budget(10);
    expect(await photos.fill(PLACE, reserve)).toBe(0);
    expect(asked).toEqual([]);
  });

  it("without a store keeps nothing and asks for nothing", async () => {
    const { photos, resolved } = setup(() => [photo(1)], null);
    const { asked, reserve } = budget(10);
    expect(await photos.fill(PLACE, reserve)).toBe(0);
    expect(asked).toEqual([]);
    expect(resolved).toEqual([]);
  });

  it("never throws", async () => {
    const store = new FakeStore();
    store.failList = true;
    const { photos } = setup(() => [photo(1)], store);
    await expect(photos.fill(PLACE, budget(10).reserve)).resolves.toBe(0);
  });
});

describe("PlacePhotos.keptOf", () => {
  it("returns each place's kept photos with their public URLs, in the order shown", async () => {
    const { photos } = setup(() => [photo(1), photo(2)]);
    await photos.fill(PLACE, async (wanted) => wanted);

    const kept = await photos.keptOf([PLACE.id, "place-unknown"]);
    expect(kept.get(PLACE.id)?.map((row) => [row.position, row.url])).toEqual([
      [0, expect.stringMatching(/^https:\/\/storage\/place-photos\/place-1\//)],
      [1, expect.stringMatching(/^https:\/\/storage\/place-photos\/place-1\//)],
    ]);
    expect(kept.has("place-unknown")).toBe(false);
  });
});
