import { describe, expect, it } from "vitest";
import { mapGooglePlaceToBasicsPatch, mapGooglePlaceToDetailsPatch } from "../src/modules/places/mapper.js";
import type { GooglePlaceV1 } from "../src/services/google/types.js";

const full: GooglePlaceV1 = {
  id: "g-1",
  displayName: { text: "Tersane İstanbul" },
  businessStatus: "OPERATIONAL",
  primaryType: "restaurant",
  types: ["restaurant", "food"],
  googleMapsUri: "https://maps.google.com/?cid=1",
  utcOffsetMinutes: 180,
  formattedAddress: "Kemankeş, Karaköy, 34425 Beyoğlu/İstanbul, Türkiye",
  shortFormattedAddress: "Kemankeş, Karaköy",
  addressComponents: [
    { longText: "Beyoğlu", types: ["administrative_area_level_2"] },
    { longText: "İstanbul", types: ["administrative_area_level_1"] },
    { longText: "Türkiye", types: ["country"] },
  ],
  location: { latitude: 41.02, longitude: 28.97 },
  rating: 4.4,
  userRatingCount: 2310,
  priceLevel: "PRICE_LEVEL_EXPENSIVE",
  nationalPhoneNumber: "0212 000 00 00",
  websiteUri: "https://tersane.example",
  regularOpeningHours: { periods: [{ open: { day: 1, hour: 9, minute: 0 } }] },
};

describe("mapGooglePlaceToBasicsPatch", () => {
  it("writes the Pro fields Google answered", () => {
    expect(mapGooglePlaceToBasicsPatch(full)).toEqual({
      name: "Tersane İstanbul",
      business_status: "operational",
      category: "restaurant",
      types: ["restaurant", "food"],
      google_moved_place_id: null,
      google_maps_uri: "https://maps.google.com/?cid=1",
      utc_offset_minutes: 180,
      address: "Kemankeş, Karaköy, 34425 Beyoğlu/İstanbul, Türkiye",
      short_formatted_address: "Kemankeş, Karaköy",
      city: "İstanbul",
      district: "Beyoğlu",
      country: "Türkiye",
      location: { latitude: 41.02, longitude: 28.97 },
    });
  });

  it("never writes Enterprise fields, nor Stashh's own columns", () => {
    const patch = mapGooglePlaceToBasicsPatch(full);
    for (const column of ["rating", "rating_count", "price_level", "phone_number", "website_url", "opening_hours"]) {
      expect(patch).not.toHaveProperty(column);
    }
    for (const column of ["thumbnail_url", "instagram_username", "recommendations", "menu_url", "google_place_id"]) {
      expect(patch).not.toHaveProperty(column);
    }
  });

  it("keeps the stored name, address and location when Google leaves them out", () => {
    const patch = mapGooglePlaceToBasicsPatch({ id: "g-1", location: { latitude: 0, longitude: 0 }, displayName: { text: "  " } });
    for (const column of ["name", "address", "short_formatted_address", "city", "district", "country", "location", "google_maps_uri", "utc_offset_minutes"]) {
      expect(patch).not.toHaveProperty(column);
    }
  });

  it("follows Google on status and type: left out means Google has none now", () => {
    expect(mapGooglePlaceToBasicsPatch({ id: "g-1" })).toEqual({
      business_status: null,
      category: null,
      types: null,
      google_moved_place_id: null,
    });
  });

  it("records where a venue moved", () => {
    expect(mapGooglePlaceToBasicsPatch({ ...full, businessStatus: "CLOSED_PERMANENTLY", movedPlaceId: "g-2" })).toMatchObject({
      business_status: "closed_permanently",
      google_moved_place_id: "g-2",
    });
  });
});

describe("mapGooglePlaceToDetailsPatch", () => {
  it("adds the Enterprise fields to the basics", () => {
    expect(mapGooglePlaceToDetailsPatch(full)).toEqual({
      ...mapGooglePlaceToBasicsPatch(full),
      rating: 4.4,
      rating_count: 2310,
      price_level: 3,
      phone_number: "0212 000 00 00",
      website_url: "https://tersane.example",
      opening_hours: [{ open: { day: 1, hour: 9, minute: 0 } }],
    });
  });

  it("clears an Enterprise field the venue no longer has", () => {
    const { websiteUri: _website, regularOpeningHours: _hours, ...rest } = full;
    expect(mapGooglePlaceToDetailsPatch(rest)).toMatchObject({ website_url: null, opening_hours: null });
  });
});
