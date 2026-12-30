import { describe, expect, it } from "vitest";
import { createInternalRecognitionRequestSchema, createRecognitionRequestSchema } from "../src/modules/recognitions/types.js";

const source_url = "https://www.instagram.com/reel/DAbc";

describe("POST /recognitions body", () => {
  it("saves nothing unless asked", () => {
    expect(createRecognitionRequestSchema.parse({ source_url })).toEqual({ source_url, save_places: false });
  });

  it("takes save_places from the iOS share sheet", () => {
    expect(createRecognitionRequestSchema.parse({ source_url, save_places: true }).save_places).toBe(true);
  });

  it("refuses a link nobody can read", () => {
    expect(createRecognitionRequestSchema.safeParse({ source_url: "https://example.com/reel/DAbc" }).success).toBe(false);
  });

  it("leaves the internal body as it was: a channel always saves", () => {
    expect(createInternalRecognitionRequestSchema.parse({ source_url })).toEqual({ source_url });
  });
});
