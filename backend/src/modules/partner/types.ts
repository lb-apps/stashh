import { z } from "zod";

/** A comma-separated query value: its parts, trimmed, empty ones dropped. */
const commaList = z.string().transform((value) =>
  value
    .split(",")
    .map((part) => part.trim())
    .filter(Boolean),
);

/** GET /partner/v1/places: Stashh place ids, comma-separated, at most 50. */
export const partnerPlacesQuerySchema = z.object({
  ids: commaList.pipe(z.array(z.uuid()).min(1).max(50)),
});

/** GET /partner/v1/places/browse: places near a point for a partner's editors. */
export const partnerBrowseQuerySchema = z.object({
  latitude: z.coerce.number().min(-90).max(90),
  longitude: z.coerce.number().min(-180).max(180),
  radius_m: z.coerce.number().int().min(1).max(20_000).default(2000),
  /** Google primary types, comma-separated: a place of any of them. */
  category: commaList.pipe(z.array(z.string().min(1)).max(20)).default([]),
  sort: z.enum(["nearest", "saves"]).default("nearest"),
  limit: z.coerce.number().int().min(1).max(100).default(50),
  cursor: z.string().min(1).optional(),
});

export type PartnerBrowseQuery = z.infer<typeof partnerBrowseQuerySchema>;
