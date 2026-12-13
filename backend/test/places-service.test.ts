import { describe, expect, it } from "vitest";
import { rootLogger } from "../src/lib/logger.js";
import type { PlacesRepository, PlaceRow, SavedPlaceInsert } from "../src/modules/places/repository.js";
import { PlacesService } from "../src/modules/places/service.js";
import type { RecognitionRepository } from "../src/modules/recognitions/repository.js";
import type { IGooglePlacesClient } from "../src/services/google/google-places-client.js";
import type { IGooglePhotoMediaClient } from "../src/services/google/google-photo-media-client.js";
import { PlacePhotos } from "../src/modules/places/photos.js";
import type { IPlaceRefresher } from "../src/modules/places/refresh.js";
import type { PlacesListQuery } from "../src/modules/places/types.js";

const OWNER = "user-1";
const RESULT = "11111111-1111-1111-1111-111111111111";

function place(id: string, googlePlaceId: string): PlaceRow {
  return {
    id,
    google_place_id: googlePlaceId,
    name: googlePlaceId,
    address: null,
    short_formatted_address: null,
    city: "İstanbul",
    district: "Kadıköy",
    country: "Türkiye",
    location: { latitude: 41, longitude: 29 },
    geo_location: null,
    category: "cafe",
    rating: null,
    rating_count: null,
    price_level: null,
    thumbnail_url: null,
    website_url: null,
    phone_number: null,
    google_maps_uri: null,
    business_status: null,
    types: null,
    opening_hours: null,
    utc_offset_minutes: 180,
    instagram_username: null,
    recommendations: [],
    created_at: "2026-10-01T00:00:00Z",
    updated_at: "2026-10-01T00:00:00Z",
    google_basics_refreshed_at: "2026-10-01T00:00:00Z",
    google_details_refreshed_at: "2026-10-01T00:00:00Z",
    google_refresh_claimed_at: null,
    google_missing_at: null,
    google_moved_place_id: null,
  };
}

class FakePlacesRepository {
  places = [place("place-a", "g-a"), place("place-b", "g-b")];
  saved: Array<SavedPlaceInsert & { id: string }> = [];
  visits: Array<{ savedPlaceId: string; at: Date }> = [];

  async getPlaceByGooglePlaceId(googlePlaceId: string) {
    return this.places.find((p) => p.google_place_id === googlePlaceId) ?? null;
  }
  async getPlaceById(id: string) {
    return this.places.find((p) => p.id === id) ?? null;
  }
  thumbnailQueries: string[][] = [];
  async getThumbnailsByGooglePlaceIds(ids: string[]) {
    this.thumbnailQueries.push(ids);
    return this.places.flatMap((p) =>
      p.google_place_id && p.thumbnail_url && ids.includes(p.google_place_id)
        ? [{ google_place_id: p.google_place_id, thumbnail_url: p.thumbnail_url }]
        : [],
    );
  }
  async insertPlaceIfAbsent(row: Partial<PlaceRow> & { google_place_id: string | null }) {
    const existing = this.places.find((p) => p.google_place_id === row.google_place_id);
    if (existing) return existing;
    const inserted = { ...place(`place-${this.places.length + 1}`, row.google_place_id ?? ""), ...row } as PlaceRow;
    this.places.push(inserted);
    return inserted;
  }
  async tryInsertSavedPlace(row: SavedPlaceInsert) {
    const existing = this.saved.find((s) => s.owner_user_id === row.owner_user_id && s.place_id === row.place_id);
    if (existing) return { row: existing, created: false };
    const inserted = { ...row, id: `saved-${this.saved.length + 1}` };
    this.saved.push(inserted);
    return { row: inserted, created: true };
  }
  async userOwnsPlace(owner: string, placeId: string) {
    return this.saved.some((s) => s.owner_user_id === owner && s.place_id === placeId);
  }
  async getSavedPlaceByCanonicalId(placeId: string, owner: string) {
    const saved = this.saved.find((s) => s.owner_user_id === owner && s.place_id === placeId);
    if (!saved) return null;
    return {
      saved_place: { notes: null, created_at: "2026-10-20T00:00:00Z", updated_at: "2026-10-20T00:00:00Z", source_recognition_task_id: null, ...saved },
      place: (await this.getPlaceById(placeId))!,
      list_ids: [],
      visits: this.visits.filter((v) => v.savedPlaceId === saved.id).map((v) => v.at.toISOString()),
      source: null,
    };
  }
  async countSavedPlaces(owner: string) {
    return this.saved.filter((s) => s.owner_user_id === owner).length;
  }
  async listSavedPlacesPage(owner: string, offset: number, limit: number) {
    const page = this.saved.filter((s) => s.owner_user_id === owner).slice(offset, offset + limit);
    return Promise.all(page.map(async (s) => (await this.getSavedPlaceByCanonicalId(s.place_id, owner))!));
  }
  async markVisited(savedPlaceId: string, _owner: string, at: Date) {
    if (!this.visits.some((v) => v.savedPlaceId === savedPlaceId)) this.visits.push({ savedPlaceId, at });
  }
  async clearVisits(savedPlaceId: string) {
    this.visits = this.visits.filter((v) => v.savedPlaceId !== savedPlaceId);
  }
}

const resultPlace = (googlePlaceId: string) => ({
  google_place_id: googlePlaceId,
  name: googlePlaceId,
  address: "",
  location: null,
  rating: null,
  thumbnail_url: null,
  instagram_username: null,
  recommendations: [],
});

class FakeRecognitionRepository {
  async getOwnedRecognitionResult(resultId: string, owner: string) {
    if (resultId !== RESULT || owner !== OWNER) return null;
    return { result: { id: RESULT, places: [resultPlace("g-a"), resultPlace("g-b")] }, taskId: "task-latest" };
  }
}

const googlePhoto = (n: number) => ({
  name: `photos/${n}`,
  widthPx: 1600,
  heightPx: 1200,
  googleMapsUri: `https://maps.google.com/photo/${n}`,
  authorAttributions: [{ displayName: `Guest ${n}`, uri: `https://maps.google.com/contrib/${n}` }],
});

const google = {
  getPlacePhotos: async () => [googlePhoto(1), googlePhoto(2), googlePhoto(3)],
  getPlaceDetails: async () => ({ status: "failed" }),
} as unknown as IGooglePlacesClient;
const photos = { resolvePhotoUri: async (name: string) => `https://lh3/${name}` } as unknown as IGooglePhotoMediaClient;

/** Records what the service asks to refresh; refreshes nothing. */
class RecordingRefresher implements IPlaceRefresher {
  basics: string[][] = [];
  details: string[] = [];
  refreshBasics(placeIds: string[]) {
    this.basics.push(placeIds);
  }
  refreshOnDetail(placeId: string) {
    this.details.push(placeId);
  }
  refreshForPartner() {}
}

function setup(googleClient: IGooglePlacesClient = google, media: IGooglePhotoMediaClient = photos) {
  const repo = new FakePlacesRepository();
  const refresher = new RecordingRefresher();
  const service = new PlacesService(
    repo as unknown as PlacesRepository,
    new FakeRecognitionRepository() as unknown as RecognitionRepository,
    googleClient,
    media,
    { refresher, photos: new PlacePhotos(googleClient, media, null, 8, rootLogger) },
    rootLogger,
  );
  return { repo, service, refresher };
}

describe("PlacesService.addPlaces from a recognition", () => {
  it("links each saved place to the owner's task that found it", async () => {
    const { repo, service } = setup();
    const { results } = await service.addPlaces(OWNER, { source: "recognition", recognition_result_id: RESULT, place_ids: ["g-a", "g-b"] });

    expect(results.map((r) => r.created)).toEqual([true, true]);
    expect(repo.saved.map((s) => s.source_recognition_task_id)).toEqual(["task-latest", "task-latest"]);
  });

  it("keeps a place's first source when it is saved again", async () => {
    const { repo, service } = setup();
    await service.saveRecognitionPlaces(OWNER, [resultPlace("g-a")], "task-dm");
    const { results } = await service.addPlaces(OWNER, { source: "recognition", recognition_result_id: RESULT, place_ids: ["g-a"] });

    expect(results[0]!.created).toBe(false);
    expect(repo.saved).toHaveLength(1);
    expect(repo.saved[0]!.source_recognition_task_id).toBe("task-dm");
  });

  it("refuses a result the owner never recognized", async () => {
    const { service } = setup();
    await expect(service.addPlaces("someone-else", { source: "recognition", recognition_result_id: RESULT, place_ids: ["g-a"] })).rejects.toMatchObject({
      status: 403,
    });
  });
});

describe("PlacesService.ensureRecognitionPlaces", () => {
  it("returns a row for every place, creating only the missing ones, and saves nothing", async () => {
    const { repo, service } = setup();
    const rows = await service.ensureRecognitionPlaces([resultPlace("g-a"), resultPlace("g-new"), resultPlace("g-a")]);

    expect(rows.get("g-a")?.id).toBe("place-a");
    expect(rows.get("g-new")?.id).toBe("place-3");
    expect(rows.size).toBe(2);
    expect(repo.places).toHaveLength(3);
    expect(repo.saved).toHaveLength(0);
  });

  it("never overwrites a place that already exists", async () => {
    const { repo, service } = setup();
    repo.places[0]!.recommendations = [{ summary: "Try the flat white", kind: "drink" }];
    await service.ensureRecognitionPlaces([{ ...resultPlace("g-a"), recommendations: [] }]);

    expect(repo.places[0]!.recommendations).toEqual([{ summary: "Try the flat white", kind: "drink" }]);
  });

  it("gives a new place the rating Place Details reports, the one the DM card then shows", async () => {
    const details = {
      ...google,
      getPlaceDetails: async (id: string) => ({
        status: "ok",
        place: { id, displayName: { text: "New" }, rating: 4.6, userRatingCount: 120 },
      }),
    } as unknown as IGooglePlacesClient;
    const { service } = setup(details);
    const rows = await service.ensureRecognitionPlaces([resultPlace("g-new")]);

    expect(rows.get("g-new")).toMatchObject({ rating: 4.6, rating_count: 120 });
  });

  it("keeps an existing place's stored rating", async () => {
    const { repo, service } = setup();
    repo.places[0]!.rating = 4.2;
    const rows = await service.ensureRecognitionPlaces([resultPlace("g-a")]);

    expect(rows.get("g-a")?.rating).toBe(4.2);
  });
});

describe("PlacesService.storedThumbnails", () => {
  it("returns the thumbnails Stashh keeps, by Google place id, asking once per place", async () => {
    const { repo, service } = setup();
    repo.places[0]!.thumbnail_url = "https://storage/place-thumbnails/g-a.jpg";

    const urls = await service.storedThumbnails(["g-a", "g-b", "g-a", "g-unknown"]);

    expect([...urls]).toEqual([["g-a", "https://storage/place-thumbnails/g-a.jpg"]]);
    expect(repo.thumbnailQueries).toEqual([["g-a", "g-b", "g-unknown"]]);
  });

  it("is empty when the read fails, so the recognition buys fresh thumbnails as before", async () => {
    const { repo, service } = setup();
    repo.getThumbnailsByGooglePlaceIds = async () => {
      throw new Error("connection reset");
    };

    expect((await service.storedThumbnails(["g-a"])).size).toBe(0);
  });
});

describe("PlacesService visits", () => {
  it("marks visited once and unmarks", async () => {
    const { repo, service } = setup();
    await repo.tryInsertSavedPlace({ owner_user_id: OWNER, place_id: "place-a" });

    const first = await service.markVisited(OWNER, "place-a");
    const again = await service.markVisited(OWNER, "place-a");
    expect(first.visited_at).not.toBeNull();
    expect(again.visited_at).toBe(first.visited_at);
    expect(repo.visits).toHaveLength(1);

    expect((await service.clearVisited(OWNER, "place-a")).visited_at).toBeNull();
  });

  it("is a 404 for a place outside the library", async () => {
    const { service } = setup();
    await expect(service.markVisited(OWNER, "place-a")).rejects.toMatchObject({ status: 404 });
  });
});

describe("PlacesService refreshes what people look at", () => {
  it("the place screen refreshes its place behind the response", async () => {
    const { repo, service, refresher } = setup();
    await repo.tryInsertSavedPlace({ owner_user_id: OWNER, place_id: "place-a" });

    expect((await service.getSavedPlace(OWNER, "place-a")).id).toBe("place-a");
    expect(refresher.details).toEqual(["place-a"]);
    expect(refresher.basics).toEqual([]);
  });

  it("marking a visit or editing notes is not a look", async () => {
    const { repo, service, refresher } = setup();
    await repo.tryInsertSavedPlace({ owner_user_id: OWNER, place_id: "place-a" });
    await service.markVisited(OWNER, "place-a");
    await service.clearVisited(OWNER, "place-a");

    expect(refresher.details).toEqual([]);
  });

  it("the library refreshes only the places on the page it serves", async () => {
    const { repo, service, refresher } = setup();
    await repo.tryInsertSavedPlace({ owner_user_id: OWNER, place_id: "place-a" });
    await repo.tryInsertSavedPlace({ owner_user_id: OWNER, place_id: "place-b" });

    const page = await service.listSavedPlaces(OWNER, { limit: 1, sort: "recent" } as PlacesListQuery);

    expect(page.data.items.map((item) => item.id)).toEqual(["place-a"]);
    expect(refresher.basics).toEqual([["place-a"]]);
  });
});

describe("PlacesService.getPlacePhotoUrls", () => {
  it("serves photos of a saved place", async () => {
    const { repo, service } = setup();
    await repo.tryInsertSavedPlace({ owner_user_id: OWNER, place_id: "place-a" });
    expect(await service.getPlacePhotoUrls(OWNER, "place-a", 2, 800)).toEqual({ urls: ["https://lh3/photos/1", "https://lh3/photos/2"], total: 3 });
  });

  it("serves the next photos from an offset, buying only those", async () => {
    const resolved: string[] = [];
    const counting = { resolvePhotoUri: async (name: string) => (resolved.push(name), `https://lh3/${name}`) } as unknown as IGooglePhotoMediaClient;
    const { repo, service } = setup(google, counting);
    await repo.tryInsertSavedPlace({ owner_user_id: OWNER, place_id: "place-a" });

    expect(await service.getPlacePhotoUrls(OWNER, "place-a", 2, 800, 2)).toEqual({ urls: ["https://lh3/photos/3"], total: 3 });
    expect(resolved).toEqual(["photos/3"]);
  });

  it("is a 404 for a place the caller has not saved, even one that exists", async () => {
    const { service } = setup();
    await expect(service.getPlacePhotoUrls(OWNER, "place-b", 2, 800)).rejects.toMatchObject({ status: 404 });
  });
});
