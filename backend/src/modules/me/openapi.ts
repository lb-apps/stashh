import { z } from "zod";
import { commonErrorResponses, registry, successEnvelope } from "../../lib/openapi.js";

const meSchema = z
  .object({
    user_id: z.uuid(),
    display_name: z.string().nullable().describe("Name on the person's Instagram profile; null when they have none or it is not known yet"),
    instagram_username: z.string().nullable().describe("Instagram username, without @; null for an account not linked to Instagram"),
    photo_url: z.url().nullable().describe("The photo the person gave their account, a 640 px square JPEG; null when they have not"),
    created_at: z.iso.datetime().describe("When the account was created"),
    saved_count: z.number().int().describe("Places in the library"),
  })
  .openapi("Me");

registry.registerPath({
  method: "get",
  path: "/me",
  tags: ["Me"],
  summary: "Get profile",
  description:
    "The signed-in account for the profile screen: the Instagram name and username it is linked to (refreshed daily by the DM service), when it joined and how many places it has saved.",
  responses: {
    200: { description: "Profile", content: { "application/json": { schema: successEnvelope(meSchema, "GetMe") } } },
    ...commonErrorResponses,
  },
});

registry.registerPath({
  method: "put",
  path: "/me/photo",
  tags: ["Me"],
  summary: "Set profile photo",
  description:
    "Makes the body the account's photo, in place of the one before. It is kept as a 640 px square JPEG without the camera's metadata. An upload that is not a readable photo is a 400 `INVALID_PHOTO`; one over 8 MB is a 413.",
  request: {
    body: { required: true, content: { "image/jpeg": { schema: { type: "string", format: "binary" } } } },
  },
  responses: {
    200: { description: "Profile with the new photo", content: { "application/json": { schema: successEnvelope(meSchema, "SetMyPhoto") } } },
    ...commonErrorResponses,
  },
});

registry.registerPath({
  method: "delete",
  path: "/me/photo",
  tags: ["Me"],
  summary: "Remove profile photo",
  description: "Deletes the account's photo.",
  responses: {
    200: { description: "Profile without a photo", content: { "application/json": { schema: successEnvelope(meSchema, "RemoveMyPhoto") } } },
    ...commonErrorResponses,
  },
});
