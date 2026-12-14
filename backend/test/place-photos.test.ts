import { afterEach, describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import sharp from "sharp";
import { rootLogger } from "../src/lib/logger.js";
import {
  PlacePhotos,
  SupabasePlacePhotoStore,
  isVenueAuthor,
  photoFingerprint,
  pickPlacePhotos,
  stripPathOf,
  type PickedPhoto,
  type PlacePhotoStore,
} from "../src/modules/places/photos.js";
import type { PlacePhotoInsert, PlacePhotoRow, PlacesRepository } from "../src/modules/places/repository.js";
import type { IGooglePlacesClient } from "../src/services/google/google-places-client.js";
import type { IGooglePhotoMediaClient } from "../src/services/google/google-photo-media-client.js";
import type { GooglePhotoV1 } from "../src/services/google/types.js";
import type { Database } from "../src/types/database.js";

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

/** A photo kept before this test, at the size its file has. */
function keptRow(google: GooglePhotoV1, file: { width: number; height: number; storage_path?: string; position?: number }): PlacePhotoRow {
  const fingerprint = photoFingerprint(google);
  return {
    place_id: PLACE.id,
    fingerprint,
    position: file.position ?? 0,
    storage_path: file.storage_path ?? `${PLACE.id}/${fingerprint}-${file.width}w.jpg`,
    width: file.width,
    height: file.height,
    author_name: null,
    author_uri: null,
    from_venue: false,
    google_maps_uri: google.googleMapsUri ?? null,
    stored_at: "2026-12-12T00:00:00Z",
  };
}

/** Kept photos in memory. */
class FakeStore implements PlacePhotoStore {
  rows: PlacePhotoRow[] = [];
  saved: Array<{ position: number; sourceUri: string }> = [];
  removed: string[] = [];
  replaced: string[] = [];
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
  stripUrl(row: PlacePhotoRow) {
    return `https://storage/place-photos/strip/${row.storage_path}`;
  }
  async save(placeId: string, picked: PickedPhoto, position: number, sourceUri: string, replacing?: PlacePhotoRow) {
    if (this.failSave) throw new Error("bucket not found");
    this.saved.push({ position, sourceUri });
    if (replacing) {
      this.replaced.push(replacing.storage_path);
      this.rows = this.rows.filter((row) => row !== replacing);
    }
    // The kept file: Google's photo at 1600 px wide at most.
    const width = picked.width === null ? null : Math.min(picked.width, 1600);
    const height = picked.width === null || picked.height === null ? picked.height : Math.round((picked.height * width!) / picked.width);
    this.rows.push({
      place_id: placeId,
      fingerprint: picked.fingerprint,
      position,
      storage_path: `${placeId}/${picked.fingerprint}-${width}w.jpg`,
      width,
      height,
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
    expect(again.urls.every((url) => url.startsWith("https://storage/place-photos/strip/place-1/"))).toBe(true);
    expect(resolved).toEqual([]);

    const next = await photos.page(PLACE, 2, 2, 800);
    expect(next.urls).toHaveLength(1);
    expect(resolved).toHaveLength(1);
  });

  it("fetches a photo it will keep at the kept width, whatever width was asked", async () => {
    const { photos, store, resolved } = setup(() => [photo(1)]);
    await photos.page(PLACE, 0, 1, 800);
    await flush();
    expect(resolved.map((call) => call.width)).toEqual([1600]);
    expect(store!.saved).toHaveLength(1);
  });

  it("serves the strip's copy to a strip-sized ask, and the full copy to a wider one", async () => {
    const { photos } = setup(() => [photo(1)]);
    await photos.page(PLACE, 0, 1, 800);
    await flush();
    expect((await photos.page(PLACE, 0, 1, 800)).urls[0]).toMatch(/^https:\/\/storage\/place-photos\/strip\//);
    expect((await photos.page(PLACE, 0, 1, 1200)).urls[0]).toMatch(/^https:\/\/storage\/place-photos\/place-1\//);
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

  it("without a store, behaves as before: live photos at the width asked, nothing kept", async () => {
    const { photos, resolved } = setup(() => [photo(1), photo(2)], null);
    expect(await photos.page(PLACE, 0, 2, 800)).toMatchObject({ total: 2 });
    expect(resolved.map((call) => call.width)).toEqual([800, 800]);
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
    expect(resolved.every((call) => call.width === 1600)).toBe(true);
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

  it("fetches again a kept photo narrower than it would be kept now, in place of the old copy", async () => {
    const list = [photo(1, { width: 4032, height: 3024 })];
    const store = new FakeStore();
    store.rows.push(keptRow(list[0]!, { width: 800, height: 600, storage_path: "place-1/old.jpg" }));
    const { photos, resolved } = setup(() => list, store);
    const { asked, reserve } = budget(10);

    expect(await photos.fill(PLACE, reserve)).toBe(1);
    expect(asked).toEqual([1]);
    expect(resolved.map((call) => call.width)).toEqual([1600]);
    expect(store.replaced).toEqual(["place-1/old.jpg"]);
    expect(store.rows.map((row) => row.width)).toEqual([1600]);
  });

  it("does not fetch again a photo kept as wide as Google has it", async () => {
    const list = [photo(1, { width: 1024, height: 768 })];
    const store = new FakeStore();
    store.rows.push(keptRow(list[0]!, { width: 1024, height: 768 }));
    const { photos, resolved } = setup(() => list, store);
    const { asked, reserve } = budget(10);

    expect(await photos.fill(PLACE, reserve)).toBe(0);
    expect(asked).toEqual([]);
    expect(resolved).toEqual([]);
  });

  it("asks Google for the list only while a full place may hold a photo narrower than Google has it", async () => {
    // The last of the place's eight photos, as kept; the other seven are 1600 px files.
    const cases: Array<{ last: { width: number; storage_path?: string }; lists: boolean }> = [
      { last: { width: 1600 }, lists: false },
      // Fetched at 1600 and narrower: Google's photo is that wide.
      { last: { width: 941 }, lists: false },
      // Kept before 2026-12-14, fetched at 800: narrower is Google's own width, 800 may be cut down.
      { last: { width: 640, storage_path: "place-1/legacy.jpg" }, lists: false },
      { last: { width: 800, storage_path: "place-1/legacy.jpg" }, lists: true },
    ];
    for (const { last, lists } of cases) {
      const list = Array.from({ length: 8 }, (_, n) => photo(n + 1));
      const store = new FakeStore();
      store.rows.push(...list.slice(0, 7).map((p, position) => keptRow(p, { width: 1600, height: 1200, position })));
      store.rows.push(keptRow(list[7]!, { height: 600, position: 7, ...last }));
      let listings = 0;
      const { photos } = setup(() => (listings++, list), store);

      await photos.fill(PLACE, budget(10).reserve);
      expect(listings > 0, JSON.stringify(last)).toBe(lists);
    }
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

/** A real image file: what Google serves, or what Stashh keeps. */
async function image(format: "jpeg" | "png", width: number, height: number): Promise<Uint8Array<ArrayBuffer>> {
  const data = await sharp({ create: { width, height, channels: 3, background: "#c08850" } })[format]().toBuffer();
  return new Uint8Array(data);
}

describe("stripPathOf", () => {
  it("is the 800 px copy beside a wider kept file, and any other kept file itself", () => {
    const cases: Array<[string, string]> = [
      ["place-1/f1-1600w.jpg", "place-1/f1-800w.jpg"],
      ["place-1/f1-1024w.jpg", "place-1/f1-800w.jpg"],
      ["place-1/f1-800w.jpg", "place-1/f1-800w.jpg"],
      ["place-1/f1-640w.jpg", "place-1/f1-640w.jpg"],
      // Kept before 2026-12-14: one 800 px file, named without its width.
      ["place-1/f1.jpg", "place-1/f1.jpg"],
      ["place-1/f1.png", "place-1/f1.png"],
    ];
    for (const [kept, strip] of cases) expect(stripPathOf({ storage_path: kept }), kept).toBe(strip);
  });
});

describe("SupabasePlacePhotoStore.save", () => {
  afterEach(() => vi.unstubAllGlobals());

  function setupStore() {
    const rows: PlacePhotoInsert[] = [];
    const uploads: Array<{ path: string; contentType: string; bytes: Uint8Array }> = [];
    const removed: string[] = [];
    const repo = { upsertPlacePhoto: async (row: PlacePhotoInsert) => void rows.push(row) } as unknown as PlacesRepository;
    const supabase = {
      storage: {
        from: () => ({
          upload: async (path: string, bytes: Uint8Array, options: { contentType: string }) => (
            uploads.push({ path, contentType: options.contentType, bytes }), { data: { path }, error: null }
          ),
          remove: async (paths: string[]) => (removed.push(...paths), { data: [], error: null }),
        }),
      },
    } as unknown as SupabaseClient<Database>;
    return { rows, uploads, removed, store: new SupabasePlacePhotoStore(repo, supabase, "place-photos", rootLogger) };
  }

  function picked(width: number, height: number): PickedPhoto {
    return { name: "places/g-1/photos/p", fingerprint: "f1", width, height, authorName: "Guest", authorUri: null, fromVenue: false, googleMapsUri: null };
  }

  function download(file: Uint8Array<ArrayBuffer>, type: string) {
    vi.stubGlobal("fetch", async () => new Response(file, { headers: { "content-type": type } }));
  }

  it("keeps Google's JPEG as it came, at the file's own size, and an 800 px copy for the strip beside it", async () => {
    // Google says 3024x4032; scaled to 1600 wide that is 2133.3 tall, and Google may round it either way.
    const file = await image("jpeg", 1600, 2134);
    download(file, "image/jpeg");
    const { rows, uploads, store } = setupStore();

    await store.save("place-1", picked(3024, 4032), 0, "https://lh3/p=w1600");

    expect(uploads.map((upload) => upload.path)).toEqual(["place-1/f1-1600w.jpg", "place-1/f1-800w.jpg"]);
    expect(Buffer.from(uploads[0]!.bytes).equals(Buffer.from(file))).toBe(true);
    const strip = await sharp(uploads[1]!.bytes).metadata();
    expect([strip.format, strip.width, strip.height]).toEqual(["jpeg", 800, 1067]);
    expect(rows).toMatchObject([{ storage_path: "place-1/f1-1600w.jpg", width: 1600, height: 2134 }]);
  });

  it("keeps a PNG as a JPEG", async () => {
    download(await image("png", 1600, 2844), "image/png");
    const { rows, uploads, store } = setupStore();

    await store.save("place-1", picked(941, 1672), 0, "https://lh3/p=w1600");

    expect(uploads.map((upload) => [upload.path, upload.contentType])).toEqual([
      ["place-1/f1-1600w.jpg", "image/jpeg"],
      ["place-1/f1-800w.jpg", "image/jpeg"],
    ]);
    expect((await sharp(uploads[0]!.bytes).metadata()).format).toBe("jpeg");
    expect(rows).toMatchObject([{ storage_path: "place-1/f1-1600w.jpg", width: 1600, height: 2844 }]);
  });

  it("keeps a photo turned by its EXIF at the size it shows, and the strip's copy turned with it", async () => {
    // Stored 1600x1200, shown 1200x1600: EXIF orientation 6 turns it a quarter clockwise.
    const turned = await sharp({ create: { width: 1600, height: 1200, channels: 3, background: "#c08850" } })
      .jpeg()
      .withMetadata({ orientation: 6 })
      .toBuffer();
    download(new Uint8Array(turned), "image/jpeg");
    const { rows, uploads, store } = setupStore();

    await store.save("place-1", picked(3024, 4032), 0, "https://lh3/p=w1600");

    expect(rows).toMatchObject([{ width: 1200, height: 1600 }]);
    const strip = await sharp(uploads[1]!.bytes).metadata();
    expect([strip.width, strip.height]).toEqual([800, 1067]);
  });

  it("keeps one file when the photo is no wider than the strip", async () => {
    download(await image("jpeg", 640, 480), "image/jpeg");
    const { rows, uploads, store } = setupStore();

    await store.save("place-1", picked(640, 480), 0, "https://lh3/p=w1600");

    expect(uploads.map((upload) => upload.path)).toEqual(["place-1/f1-640w.jpg"]);
    expect(rows).toMatchObject([{ storage_path: "place-1/f1-640w.jpg", width: 640, height: 480 }]);
  });

  it("deletes the files of the copy it replaces, never the ones it has just kept", async () => {
    const cases: Array<{ replaced: string; removed: string[] }> = [
      { replaced: "place-1/f1.jpg", removed: ["place-1/f1.jpg"] },
      { replaced: "place-1/f1-1024w.jpg", removed: ["place-1/f1-1024w.jpg"] },
      { replaced: "place-1/f1-1600w.jpg", removed: [] },
    ];
    for (const { replaced, removed: want } of cases) {
      download(await image("jpeg", 1600, 1200), "image/jpeg");
      const { removed, store } = setupStore();
      const old = { storage_path: replaced } as PlacePhotoRow;
      await store.save("place-1", picked(4032, 3024), 0, "https://lh3/p=w1600", old);
      expect(removed, replaced).toEqual(want);
    }
  });

  it("keeps nothing when the download is not an image", async () => {
    vi.stubGlobal("fetch", async () => new Response("<html>Quota exceeded</html>", { headers: { "content-type": "text/html" } }));
    const { rows, uploads, store } = setupStore();

    await expect(store.save("place-1", picked(3470, 2287), 0, "https://lh3/p=w1600")).rejects.toThrow("not an image");
    expect(uploads).toEqual([]);
    expect(rows).toEqual([]);
  });
});
