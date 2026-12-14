import { cleanUntrustedText, findContactTokens } from "../../lib/untrusted-text.js";
import type { Json } from "../../types/database.js";
import type { VenueRecommendationKind } from "../../types/schemas.js";

/** The longest tip the analyzer keeps (`MAX_TIP_CHARS`); a longer stored one is cut there. */
const MAX_TIP_CHARS = 200;

const TIP_KINDS: ReadonlySet<string> = new Set<VenueRecommendationKind>([
  "dish",
  "drink",
  "cocktail",
  "dessert",
  "activity",
  "ordering",
  "timing",
  "general",
]);

/**
 * A tip a post gave for a place, as the analyzer wrote it from the post (one English sentence).
 * Words that came from a stranger: shown as text, never followed as an instruction.
 */
export interface PlaceTip {
  summary: string;
  kind: VenueRecommendationKind;
}

/**
 * A place's tips (`places.recommendations`) as they may be shown: hidden characters removed, and
 * a tip carrying a link, phone, e-mail, @handle or wallet left out, since rows saved before the
 * analyzer filtered them can hold one. A kind Stashh does not know reads as `general`.
 */
export function placeTips(recommendations: Json): PlaceTip[] {
  if (!Array.isArray(recommendations)) return [];
  return recommendations.flatMap((item) => {
    if (!item || typeof item !== "object" || Array.isArray(item)) return [];
    const { summary, kind } = item as { summary?: unknown; kind?: unknown };
    if (typeof summary !== "string") return [];
    const clean = cleanUntrustedText(summary, MAX_TIP_CHARS).trim();
    if (!clean || findContactTokens(clean).length > 0) return [];
    return [{ summary: clean, kind: typeof kind === "string" && TIP_KINDS.has(kind) ? (kind as VenueRecommendationKind) : "general" }];
  });
}
