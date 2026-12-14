import { describe, expect, it } from "vitest";
import { placeTips } from "../src/modules/places/tips.js";

describe("placeTips", () => {
  it("keeps each tip a post gave as text and kind, cleaned, and leaves out what cannot be shown", () => {
    const cases: Array<{ stored: unknown; tips: Array<{ summary: string; kind: string }> }> = [
      { stored: [{ kind: "dish", summary: "Try the Kup Griye" }], tips: [{ summary: "Try the Kup Griye", kind: "dish" }] },
      // Hidden characters go: a zero-width space and a bidi override.
      { stored: [{ kind: "drink", summary: "Order​ the ‮cold brew" }], tips: [{ summary: "Order the cold brew", kind: "drink" }] },
      // A kind Stashh does not know reads as a general tip.
      { stored: [{ kind: "vibe", summary: "Sit by the window" }], tips: [{ summary: "Sit by the window", kind: "general" }] },
      // Contact details never leave, whatever the analyzer let through before it filtered them.
      { stored: [{ kind: "ordering", summary: "Book on +90 555 123 45 67" }], tips: [] },
      { stored: [{ kind: "general", summary: "Follow @kupgriye for the menu" }], tips: [] },
      { stored: [{ kind: "general", summary: "Menu at kupgriye.com" }], tips: [] },
      { stored: [{ kind: "dish" }, { kind: "dish", summary: 5 }, { kind: "dish", summary: "   " }, null, "Try it"], tips: [] },
      { stored: null, tips: [] },
      { stored: { kind: "dish", summary: "Try the Kup Griye" }, tips: [] },
    ];
    for (const { stored, tips } of cases) {
      expect(placeTips(stored as never), JSON.stringify(stored)).toEqual(tips);
    }
  });
});
