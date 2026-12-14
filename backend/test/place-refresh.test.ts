import { describe, expect, it } from "vitest";
import { rootLogger } from "../src/lib/logger.js";
import { PlaceRefresher, type RefreshSettings } from "../src/modules/places/refresh.js";
import type { ClaimedRefresh, PlacesRepository, RefreshTier } from "../src/modules/places/repository.js";
import type { IGooglePlacesClient } from "../src/services/google/google-places-client.js";
import type { GooglePhotoV1, PlaceLookup } from "../src/services/google/types.js";
import type { GoogleCallOptions } from "../src/services/google/usage.js";

const SETTINGS: RefreshSettings = {
  basicsStaleDays: 7,
  basicsMonthlyLimit: 5000,
  detailsStaleDays: 90,
  detailsMonthlyLimit: 1000,
  partnerDetailsStaleDays: 30,
  maxPerResponse: 20,
};

type ClaimParams = Parameters<PlacesRepository["claimPlaceRefreshes"]>[0];

/** Claims what `due` lists for a tier, like the SQL function minus ages and limits. */
class FakeRefreshRepo {
  due: Record<RefreshTier, ClaimedRefresh[]> = { basics: [], details: [] };
  claims: ClaimParams[] = [];
  updates: Array<{ placeId: string; patch: Record<string, unknown> }> = [];
  failClaims = false;
  failUpdates = false;

  async claimPlaceRefreshes(params: ClaimParams): Promise<ClaimedRefresh[]> {
    this.claims.push(params);
    if (this.failClaims) throw new Error("connection reset");
    return this.due[params.tier].filter((place) => params.placeIds.includes(place.place_id)).slice(0, params.max);
  }

  async updatePlace(placeId: string, patch: Record<string, unknown>): Promise<void> {
    if (this.failUpdates) throw new Error("statement timeout");
    this.updates.push({ placeId, patch });
  }
}

const claimed = (n: number, name = `Place ${n}`): ClaimedRefresh => ({ place_id: `place-${n}`, google_place_id: `g-${n}`, name });

function setup(answer: (tier: RefreshTier, googlePlaceId: string) => Promise<PlaceLookup>, settings: RefreshSettings = SETTINGS) {
  const repo = new FakeRefreshRepo();
  const calls: Array<{ tier: RefreshTier; googlePlaceId: string }> = [];
  const options: Array<GoogleCallOptions | undefined> = [];
  const google = {
    getPlaceBasics: (id: string, opts?: GoogleCallOptions) => (
      calls.push({ tier: "basics", googlePlaceId: id }), options.push(opts), answer("basics", id)
    ),
    getPlaceDetails: (id: string, opts?: GoogleCallOptions) => (
      calls.push({ tier: "details", googlePlaceId: id }), options.push(opts), answer("details", id)
    ),
  } as unknown as IGooglePlacesClient;
  const kept: Array<{ placeId: string; placeName: string; photos: GooglePhotoV1[] }> = [];
  const photos = {
    keepInStep: async (placeId: string, placeName: string, list: GooglePhotoV1[]) => {
      kept.push({ placeId, placeName, photos: list });
    },
  };
  const refresher = new PlaceRefresher(repo, google, photos, settings, rootLogger);
  return { repo, calls, options, kept, refresher };
}

const ok = (place: Record<string, unknown> = {}): Promise<PlaceLookup> =>
  Promise.resolve({ status: "ok", place: { id: "g", displayName: { text: "Fresh name" }, businessStatus: "OPERATIONAL", rating: 4.8, ...place } });

describe("PlaceRefresher basics (a list's page)", () => {
  it("claims the page's places once each, within the per-response cap and the basics limit", async () => {
    const { repo, refresher } = setup(() => ok());
    await refresher.refreshBasicsNow(["place-1", "place-2", "place-1"]);

    expect(repo.claims).toEqual([{ placeIds: ["place-1", "place-2"], tier: "basics", staleDays: 7, max: 20, monthlyLimit: 5000 }]);
  });

  it("rewrites the Pro fields, stamps basics, clears the claim and brings photos in step", async () => {
    const photos = [{ name: "photos/a", googleMapsUri: "https://maps/a" }];
    const { repo, calls, kept, refresher } = setup(() => ok({ photos }));
    repo.due.basics = [claimed(1)];

    const batch = await refresher.refreshBasicsNow(["place-1"]);

    expect(batch).toEqual({ tier: "basics", claimed: 1, ok: 1, moved: 0, missing: 0, failed: 0 });
    expect(calls).toEqual([{ tier: "basics", googlePlaceId: "g-1" }]);
    const { patch } = repo.updates[0]!;
    expect(patch).toMatchObject({ name: "Fresh name", business_status: "operational", google_refresh_claimed_at: null, google_missing_at: null });
    expect(patch["google_basics_refreshed_at"]).toEqual(expect.any(String));
    expect(patch).not.toHaveProperty("google_details_refreshed_at");
    expect(patch).not.toHaveProperty("rating");
    expect(kept).toEqual([{ placeId: "place-1", placeName: "Fresh name", photos }]);
  });

  it("calls Google as reserved: the claim counted the call, so the client does not count it again", async () => {
    const { repo, options, refresher } = setup(() => ok());
    repo.due.basics = [claimed(1)];
    repo.due.details = [claimed(2)];

    await refresher.refreshBasicsNow(["place-1"]);
    await refresher.refreshOnDetailNow("place-2");
    expect(options).toEqual([{ reserved: true }, { reserved: true }]);
  });

  it("claims nothing when nothing is due", async () => {
    const { calls, refresher } = setup(() => ok());
    expect(await refresher.refreshBasicsNow(["place-1"])).toBeNull();
    expect(calls).toEqual([]);
  });

  it("is off when its monthly limit or the per-response cap is 0", async () => {
    for (const settings of [{ ...SETTINGS, basicsMonthlyLimit: 0 }, { ...SETTINGS, maxPerResponse: 0 }]) {
      const { repo, refresher } = setup(() => ok(), settings);
      repo.due.basics = [claimed(1)];
      expect(await refresher.refreshBasicsNow(["place-1"])).toBeNull();
      expect(repo.claims).toEqual([]);
    }
  });
});

describe("PlaceRefresher for a partner's places", () => {
  it("claims details at the partner's age (30 days), within the per-response cap and the details limit", async () => {
    const { repo, calls, refresher } = setup(() => ok());
    repo.due.details = [claimed(1)];

    const batches = await refresher.refreshForPartnerNow(["place-1", "place-2", "place-1"]);

    expect(repo.claims[0]).toEqual({ placeIds: ["place-1", "place-2"], tier: "details", staleDays: 30, max: 20, monthlyLimit: 1000 });
    expect(batches.map((batch) => batch.tier)).toEqual(["details"]);
    expect(calls).toEqual([{ tier: "details", googlePlaceId: "g-1" }]);
  });

  it("then refreshes basics for the places details did not take", async () => {
    const { repo, calls, refresher } = setup(() => ok());
    repo.due.details = [claimed(1)];
    repo.due.basics = [claimed(2)];

    const batches = await refresher.refreshForPartnerNow(["place-1", "place-2"]);

    expect(repo.claims.map((claim) => [claim.tier, claim.staleDays])).toEqual([
      ["details", 30],
      ["basics", 7],
    ]);
    expect(batches.map((batch) => batch.tier)).toEqual(["details", "basics"]);
    expect(calls).toEqual([
      { tier: "details", googlePlaceId: "g-1" },
      { tier: "basics", googlePlaceId: "g-2" },
    ]);
  });

  it("leaves the place screen at its own age: the 30 days apply to this path only", async () => {
    const { repo, refresher } = setup(() => ok());
    await refresher.refreshOnDetailNow("place-1");
    expect(repo.claims[0]).toMatchObject({ tier: "details", staleDays: 90 });
  });

  it("with a details limit of 0, asks only for basics", async () => {
    const { repo, refresher } = setup(() => ok(), { ...SETTINGS, detailsMonthlyLimit: 0 });
    repo.due.details = [claimed(1)];
    await refresher.refreshForPartnerNow(["place-1"]);
    expect(repo.claims.map((claim) => claim.tier)).toEqual(["basics"]);
  });

  it("returns at once, before Google answers", () => {
    const { repo, calls, refresher } = setup(() => new Promise<PlaceLookup>(() => {}));
    repo.due.details = [claimed(1)];
    expect(refresher.refreshForPartner(["place-1"])).toBeUndefined();
    expect(calls).toEqual([]);
  });
});

describe("PlaceRefresher on the place screen", () => {
  it("refreshes details when they are due and within the month's limit, stamping both tiers", async () => {
    const { repo, calls, refresher } = setup(() => ok());
    repo.due.details = [claimed(1)];

    const batch = await refresher.refreshOnDetailNow("place-1");

    expect(batch?.tier).toBe("details");
    expect(repo.claims).toEqual([{ placeIds: ["place-1"], tier: "details", staleDays: 90, max: 1, monthlyLimit: 1000 }]);
    expect(calls).toEqual([{ tier: "details", googlePlaceId: "g-1" }]);
    const { patch } = repo.updates[0]!;
    expect(patch).toMatchObject({ rating: 4.8 });
    expect(patch["google_details_refreshed_at"]).toEqual(patch["google_basics_refreshed_at"]);
  });

  it("refreshes basics instead when details are not due or their limit is reached", async () => {
    const { repo, calls, refresher } = setup(() => ok());
    repo.due.basics = [claimed(1)];

    expect((await refresher.refreshOnDetailNow("place-1"))?.tier).toBe("basics");
    expect(repo.claims.map((claim) => claim.tier)).toEqual(["details", "basics"]);
    expect(calls).toEqual([{ tier: "basics", googlePlaceId: "g-1" }]);
  });

  it("with a details limit of 0, asks only for basics", async () => {
    const { repo, refresher } = setup(() => ok(), { ...SETTINGS, detailsMonthlyLimit: 0 });
    repo.due.details = [claimed(1)];
    repo.due.basics = [claimed(1)];

    expect((await refresher.refreshOnDetailNow("place-1"))?.tier).toBe("basics");
    expect(repo.claims.map((claim) => claim.tier)).toEqual(["basics"]);
  });

  it("returns at once, before Google answers", () => {
    const { repo, calls, refresher } = setup(() => new Promise<PlaceLookup>(() => {}));
    repo.due.details = [claimed(1)];

    expect(refresher.refreshOnDetail("place-1")).toBeUndefined();
    expect(refresher.refreshBasics(["place-1"])).toBeUndefined();
    expect(calls).toEqual([]);
  });
});

describe("PlaceRefresher outcomes", () => {
  it("marks a place Google no longer knows as missing, and stamps nothing", async () => {
    const { repo, kept, refresher } = setup(() => Promise.resolve({ status: "not_found" }));
    repo.due.basics = [claimed(1)];

    expect(await refresher.refreshBasicsNow(["place-1"])).toMatchObject({ missing: 1 });
    expect(repo.updates).toEqual([{ placeId: "place-1", patch: { google_missing_at: expect.any(String), google_refresh_claimed_at: null } }]);
    expect(kept).toEqual([]);
  });

  it("leaves the row as stored when the call fails; the claim runs out and a later look retries", async () => {
    const { repo, refresher } = setup(() => Promise.resolve({ status: "failed" }));
    repo.due.basics = [claimed(1)];

    expect(await refresher.refreshBasicsNow(["place-1"])).toMatchObject({ failed: 1 });
    expect(repo.updates).toEqual([]);
  });

  it("counts a moved venue and keeps where it moved", async () => {
    const { repo, refresher } = setup(() => ok({ businessStatus: "CLOSED_PERMANENTLY", movedPlaceId: "g-new" }));
    repo.due.basics = [claimed(1)];

    expect(await refresher.refreshBasicsNow(["place-1"])).toMatchObject({ moved: 1 });
    expect(repo.updates[0]!.patch).toMatchObject({ business_status: "closed_permanently", google_moved_place_id: "g-new" });
  });

  it("picks photos by the stored name when Google gives none", async () => {
    const { repo, kept, refresher } = setup(() => Promise.resolve({ status: "ok", place: { id: "g-1" } }));
    repo.due.basics = [claimed(1, "Stored name")];

    await refresher.refreshBasicsNow(["place-1"]);
    expect(kept[0]).toMatchObject({ placeName: "Stored name", photos: [] });
  });

  it("refreshes a page in batches and reports every place", async () => {
    const { repo, refresher } = setup((_tier, id) => (id === "g-3" ? Promise.resolve({ status: "failed" }) : ok()));
    repo.due.basics = [1, 2, 3, 4, 5, 6].map((n) => claimed(n));

    expect(await refresher.refreshBasicsNow([1, 2, 3, 4, 5, 6].map((n) => `place-${n}`))).toEqual({
      tier: "basics",
      claimed: 6,
      ok: 5,
      moved: 0,
      missing: 0,
      failed: 1,
    });
  });

  it("never throws: a failed claim or a failed save is logged and dropped", async () => {
    const claimFails = setup(() => ok());
    claimFails.repo.failClaims = true;
    expect(() => claimFails.refresher.refreshBasics(["place-1"])).not.toThrow();
    expect(() => claimFails.refresher.refreshOnDetail("place-1")).not.toThrow();
    await new Promise((resolve) => setTimeout(resolve, 0));

    const saveFails = setup(() => ok());
    saveFails.repo.failUpdates = true;
    saveFails.repo.due.basics = [claimed(1)];
    expect(await saveFails.refresher.refreshBasicsNow(["place-1"])).toMatchObject({ failed: 1 });
  });
});
