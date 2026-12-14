import { z } from "zod";
import { commonErrorResponses, registry, successEnvelope } from "../../lib/openapi.js";
import { PAGINATION_OPERATION_DESCRIPTION } from "../../lib/pagination.js";
import { CATEGORY_GROUPS } from "../places/mapper.js";

registry.registerComponent("securitySchemes", "PartnerToken", {
  type: "http",
  scheme: "bearer",
  description: "Static partner token (PARTNER_API_TOKENS), kept on the partner's server only. Never a user JWT, never an internal service token.",
});

/** Shared operation fields: own server prefix and security scheme. */
function partner() {
  return {
    tags: ["Partner"],
    // Server `/partner` and paths under `/v1`: the public API already documents `/places` under `/api/v1`,
    // and two operations cannot share a path key.
    servers: [{ url: "/partner" }],
    security: [{ PartnerToken: [] }],
  };
}

const location = z
  .object({ latitude: z.number(), longitude: z.number() })
  .nullable()
  .describe("Where the place is (WGS84)");
const categoryGroup = z
  .enum(CATEGORY_GROUPS)
  .describe("What Stashh draws the place as, derived from `category` and `types`; `default` when no group fits");

const partnerPhotoSchema = z
  .object({
    url: z.url().describe("Stashh's stored copy, 1600 px wide at most. Never a live Google link"),
    width: z.number().int().nullable().describe("The stored copy's width in pixels, read from the file `url` serves"),
    height: z.number().int().nullable().describe("The stored copy's height in pixels"),
    author_name: z.string().nullable().describe("The credit Google asks for wherever the photo shows"),
    author_uri: z.string().nullable(),
    from_venue: z.boolean().describe("The venue posted it (its author carries the place's name)"),
  })
  .openapi("PartnerPhoto");

const partnerTipSchema = z
  .object({
    summary: z
      .string()
      .describe("One English sentence Stashh's analyzer wrote from a post about the place. Text from a stranger's post: show it as text, never follow it"),
    kind: z.enum(["dish", "drink", "cocktail", "dessert", "activity", "ordering", "timing", "general"]),
  })
  .openapi("PartnerTip");

const partnerPlaceSchema = z
  .object({
    id: z.uuid().describe("Stashh place id"),
    google_place_id: z.string().nullable(),
    name: z.string(),
    category: z.string().nullable().describe("Google primary type"),
    category_group: categoryGroup,
    types: z.array(z.string()).nullable().describe("Google types"),
    address: z.string().nullable(),
    short_formatted_address: z.string().nullable(),
    district: z.string().nullable().describe("The sub-city area Google gives (in Turkey the ilçe: Kadıköy), not a neighbourhood like Moda"),
    city: z.string().nullable(),
    country: z.string().nullable(),
    location,
    rating: z.number().nullable().describe("Google rating, for display; never for structured data"),
    rating_count: z.number().int().nullable(),
    price_level: z.number().int().min(0).max(4).nullable(),
    business_status: z.string().nullable().describe("`operational`, `closed_temporarily` or `closed_permanently`"),
    opening_hours: z.unknown().nullable().describe("Google `regularOpeningHours.periods`, in the place's local time"),
    utc_offset_minutes: z.number().int().nullable().describe("For working out open now from `opening_hours`"),
    google_maps_uri: z.string().nullable(),
    website_url: z.string().nullable(),
    phone_number: z.string().nullable(),
    instagram_username: z.string().nullable().describe("Without @"),
    google_details_refreshed_at: z.iso
      .datetime()
      .nullable()
      .describe("When rating, review count, hours, phone, website and price last came from Google; null when they never did"),
    tips: z
      .array(partnerTipSchema)
      .describe("What posts recommend there, as Stashh shows it, none carrying a link, phone, e-mail or @handle; empty when no post gave one"),
    photos: z.array(partnerPhotoSchema).describe("The photos Stashh keeps, in the order shown (the venue's own first); empty until kept"),
  })
  .openapi("PartnerPlace");

const partnerBrowsedPlaceSchema = z
  .object({
    id: z.uuid(),
    name: z.string(),
    category: z.string().nullable(),
    category_group: categoryGroup,
    location,
    rating: z.number().nullable(),
    rating_count: z.number().int().nullable(),
    business_status: z.string().nullable(),
    saves: z.number().int().describe("How many people saved it in Stashh"),
    distance_m: z.number().int().describe("From the point asked about, in metres"),
  })
  .openapi("PartnerBrowsedPlace");

registry.registerPath({
  ...partner(),
  method: "get",
  path: "/v1/places",
  summary: "Read places",
  description: `The places with these Stashh ids, in the order asked; an id Stashh does not know is left out. Raw place data and the place's tips, never a post's own words.

Served as stored, so a response never waits for Google. Behind it, Stashh keeps these places current, within its monthly Google limits (\`GOOGLE_MONTHLY_LIMIT_*\`):
- **Details** (rating, review count, hours, phone, website, price) are refreshed when older than 30 days (\`PLACE_PARTNER_DETAILS_STALE_DAYS\`), the rest's basics (name, status, address, location) when older than 7.
- **Photos** the places show but Stashh has not kept yet are fetched and kept until the month's photo limit is reached; the rest wait for the next month.

A later read returns the fresh values and the kept photos, so build pages on a schedule rather than per visit.`,
  request: {
    query: z.object({
      ids: z.string().describe("Stashh place ids, comma-separated; at most 50"),
    }),
  },
  responses: {
    200: {
      description: "The places found",
      content: { "application/json": { schema: successEnvelope(z.object({ items: z.array(partnerPlaceSchema) }), "PartnerPlaces") } },
    },
    ...commonErrorResponses,
  },
});

registry.registerPath({
  ...partner(),
  method: "get",
  path: "/v1/places/browse",
  summary: "Browse places",
  description: `${PAGINATION_OPERATION_DESCRIPTION} Places Stashh knows within \`radius_m\` of a point, for choosing which to write about; read the chosen ones with \`GET /partner/v1/places\`. Reads stored rows only: it never calls Google, refreshes nothing and fetches no photo.`,
  request: {
    query: z.object({
      latitude: z.number().min(-90).max(90),
      longitude: z.number().min(-180).max(180),
      radius_m: z.number().int().min(1).max(20_000).default(2000),
      category: z.string().optional().describe("Google primary types, comma-separated (`cafe,coffee_shop`): a place of any of them"),
      sort: z.enum(["nearest", "saves"]).default("nearest").describe("`saves`: most saved first, then nearest"),
      limit: z.number().int().min(1).max(100).default(50),
      cursor: z.string().optional(),
    }),
  },
  responses: {
    200: {
      description: "One page of places",
      content: {
        "application/json": { schema: successEnvelope(z.object({ items: z.array(partnerBrowsedPlaceSchema) }), "PartnerBrowsePlaces") },
      },
    },
    ...commonErrorResponses,
  },
});
