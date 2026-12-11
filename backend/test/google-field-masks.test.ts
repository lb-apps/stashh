import { describe, expect, it } from "vitest";
import {
  PLACE_BASICS_FIELD_MASK,
  PLACE_DETAILS_FIELD_MASK,
  TEXT_SEARCH_FIELD_MASK,
} from "../src/services/google/google-places-client.js";

/**
 * Fields that bill a call at the Enterprise rate, in Text Search, Nearby Search and Place Details alike:
 * https://developers.google.com/maps/documentation/places/web-service/data-fields
 */
const ENTERPRISE_FIELDS = [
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
];

/** Fields that bill at the Enterprise + Atmosphere rate (a few of them; any one is enough to fail). */
const ATMOSPHERE_FIELDS = [
  "allowsDogs",
  "delivery",
  "dineIn",
  "editorialSummary",
  "generativeSummary",
  "outdoorSeating",
  "reservable",
  "reviews",
  "reviewSummary",
  "servesCoffee",
  "takeout",
];

/** Place Details fields that bill at the IDs Only rate (free): they never raise a call's tier. */
const IDS_ONLY_FIELDS = ["attributions", "id", "movedPlace", "movedPlaceId", "name", "photos"];

const fieldsOf = (mask: string) => mask.split(",").map((field) => field.replace(/^places\./, ""));

describe("Text and Nearby Search field mask", () => {
  const fields = fieldsOf(TEXT_SEARCH_FIELD_MASK);

  it("stays inside the Pro tier", () => {
    expect(fields.filter((field) => [...ENTERPRISE_FIELDS, ...ATMOSPHERE_FIELDS].includes(field))).toEqual([]);
  });

  it("still asks for what matching and the thumbnail need", () => {
    expect(fields).toEqual(expect.arrayContaining(["id", "displayName", "shortFormattedAddress", "location", "photos", "types", "primaryType"]));
  });
});

describe("Place Details field masks", () => {
  it("a basics refresh stays inside the Pro tier", () => {
    expect(fieldsOf(PLACE_BASICS_FIELD_MASK).filter((field) => [...ENTERPRISE_FIELDS, ...ATMOSPHERE_FIELDS].includes(field))).toEqual([]);
  });

  it("a details refresh stays inside the Enterprise tier", () => {
    expect(fieldsOf(PLACE_DETAILS_FIELD_MASK).filter((field) => ATMOSPHERE_FIELDS.includes(field))).toEqual([]);
  });

  it("both carry the photo list and the moved place, which are IDs Only and cost nothing more", () => {
    for (const mask of [PLACE_BASICS_FIELD_MASK, PLACE_DETAILS_FIELD_MASK]) {
      expect(fieldsOf(mask)).toEqual(expect.arrayContaining(["photos", "movedPlaceId"]));
    }
    expect(IDS_ONLY_FIELDS).toEqual(expect.arrayContaining(["photos", "movedPlaceId"]));
  });

  it("basics has what a list shows; details adds what the place screen shows", () => {
    expect(fieldsOf(PLACE_BASICS_FIELD_MASK)).toEqual(
      expect.arrayContaining([
        "displayName",
        "businessStatus",
        "primaryType",
        "types",
        "googleMapsUri",
        "utcOffsetMinutes",
        "formattedAddress",
        "shortFormattedAddress",
        "addressComponents",
        "location",
      ]),
    );
    expect(fieldsOf(PLACE_DETAILS_FIELD_MASK)).toEqual(
      expect.arrayContaining([
        ...fieldsOf(PLACE_BASICS_FIELD_MASK),
        "rating",
        "userRatingCount",
        "priceLevel",
        "nationalPhoneNumber",
        "websiteUri",
        "regularOpeningHours",
      ]),
    );
  });
});
