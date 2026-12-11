import { describe, expect, it } from "vitest";
import { TEXT_SEARCH_FIELD_MASK } from "../src/services/google/google-places-client.js";

/**
 * Fields that bill a Text or Nearby Search at the Enterprise (or Enterprise + Atmosphere) rate:
 * https://developers.google.com/maps/documentation/places/web-service/text-search#fieldmask
 * One of them in the mask bills every search at that rate, with a fifth of Pro's free calls.
 */
const ENTERPRISE_SEARCH_FIELDS = [
  "currentOpeningHours",
  "currentSecondaryOpeningHours",
  "internationalPhoneNumber",
  "nationalPhoneNumber",
  "priceLevel",
  "priceRange",
  "rating",
  "regularOpeningHours",
  "regularSecondaryOpeningHours",
  "transitStation",
  "userRatingCount",
  "websiteUri",
  // Enterprise + Atmosphere
  "editorialSummary",
  "generativeSummary",
  "reviews",
  "reviewSummary",
];

describe("Text and Nearby Search field mask", () => {
  const fields = TEXT_SEARCH_FIELD_MASK.split(",").map((field) => field.replace(/^places\./, ""));

  it("stays inside the Pro tier", () => {
    expect(fields.filter((field) => ENTERPRISE_SEARCH_FIELDS.includes(field))).toEqual([]);
  });

  it("still asks for what matching and the thumbnail need", () => {
    expect(fields).toEqual(expect.arrayContaining(["id", "displayName", "shortFormattedAddress", "location", "photos", "types", "primaryType"]));
  });
});
