import { describe, expect, it } from "vitest";
import { RecognitionService, withRowRatings, type RecognitionResultPlace } from "../src/modules/recognitions/service.js";
import type { RecognitionRepository } from "../src/modules/recognitions/repository.js";

const stored = (googlePlaceId: string): RecognitionResultPlace => ({
  google_place_id: googlePlaceId,
  name: googlePlaceId,
  address: "",
  location: null,
  rating: null,
  thumbnail_url: null,
  instagram_username: null,
  recommendations: [],
});

describe("result place ratings", () => {
  it("are left empty by the search match", () => {
    const service = new RecognitionService({} as RecognitionRepository);
    const [place] = service.mapPipelineResultToStoredPlaces(
      {
        status: "completed",
        source_url: "https://instagram.com/p/x",
        extracted_places: [
          {
            raw_name: "Kronotrop",
            location_hint: null,
            instagram_username: null,
            recommendations: [],
            confidence_score: 0.9,
            source: "caption",
            matched_place: { google_place_id: "g-a", name: "Kronotrop", address: "Cihangir", location: null, first_photo_name: "places/g-a/photos/1" },
          },
        ],
      },
      new Map([["g-a", "https://storage/g-a.jpg"]]),
    );

    expect(place).toMatchObject({ google_place_id: "g-a", rating: null, thumbnail_url: "https://storage/g-a.jpg" });
    expect(place).not.toHaveProperty("first_photo_name");
  });

  it("come from each place's row once it exists", () => {
    const rows = new Map([
      ["g-a", { rating: 4.5 }],
      ["g-b", { rating: null }],
    ]);

    expect(withRowRatings([stored("g-a"), stored("g-b"), stored("g-c")], rows).map((p) => p.rating)).toEqual([4.5, null, null]);
  });
});
