import { Router } from "express";
import { z } from "zod";
import { sendCreated, sendError, sendNoContent, sendSuccess } from "../../http/response.js";
import { tryCreatePlacesServiceFromRequestOr503 } from "./factory.js";
import {
  addPlacesBodySchema,
  nearbyPlacesQuerySchema,
  patchSavedPlaceBodySchema,
  placePhotosQuerySchema,
  placesListQuerySchema,
} from "./types.js";
import { createSupabaseServiceClient } from "../../db/supabaseClient.js";

export const placesRouter = Router();

const placeIdParamsSchema = z.object({
  placeId: z.uuid(),
});

placesRouter.get("/", async (req, res, next) => {
  const ownerUserId = req.user?.sub;
  if (!ownerUserId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }
  const parsedQuery = placesListQuerySchema.safeParse({
    limit: req.query["limit"],
    cursor: typeof req.query["cursor"] === "string" ? req.query["cursor"] : undefined,
    sort: req.query["sort"],
    district: typeof req.query["district"] === "string" ? req.query["district"] : undefined,
    category: typeof req.query["category"] === "string" ? req.query["category"] : undefined,
  });
  if (!parsedQuery.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid query", z.flattenError(parsedQuery.error).fieldErrors);
    return;
  }
  try {
    const service = tryCreatePlacesServiceFromRequestOr503(req, res);
    if (!service) return;
    const result = await service.listSavedPlaces(ownerUserId, parsedQuery.data);
    sendSuccess(res, req, 200, result.data, result.pagination);
  } catch (err) {
    next(err);
  }
});

placesRouter.post("/", async (req, res, next) => {
  const parsedBody = addPlacesBodySchema.safeParse(req.body);
  if (!parsedBody.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid request body", z.flattenError(parsedBody.error).fieldErrors);
    return;
  }
  const ownerUserId = req.user?.sub;
  if (!ownerUserId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }
  try {
    const service = tryCreatePlacesServiceFromRequestOr503(req, res);
    if (!service) return;
    const data = await service.addPlaces(ownerUserId, parsedBody.data);
    sendCreated(res, req, data);
  } catch (err) {
    next(err);
  }
});

placesRouter.get("/photos/:placeId", async (req, res, next) => {
  const parsedParams = placeIdParamsSchema.safeParse(req.params);
  if (!parsedParams.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid place id", z.flattenError(parsedParams.error).fieldErrors);
    return;
  }
  const parsedQuery = placePhotosQuerySchema.safeParse({
    limit: req.query["limit"],
    offset: req.query["offset"],
    max_width_px: req.query["max_width_px"],
  });
  if (!parsedQuery.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid query", z.flattenError(parsedQuery.error).fieldErrors);
    return;
  }
  const ownerUserId = req.user?.sub;
  if (!ownerUserId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }
  try {
    const service = tryCreatePlacesServiceFromRequestOr503(req, res);
    if (!service) return;
    const data = await service.getPlacePhotoUrls(
      ownerUserId,
      parsedParams.data.placeId,
      parsedQuery.data.limit,
      parsedQuery.data.max_width_px,
      parsedQuery.data.offset,
    );
    // Photo links stay valid for days; the browser keeps them for one, for this user only.
    res.set("Cache-Control", "private, max-age=86400");
    sendSuccess(res, req, 200, data);
  } catch (err) {
    next(err);
  }
});

placesRouter.patch("/:placeId", async (req, res, next) => {
  const parsedParams = placeIdParamsSchema.safeParse(req.params);
  if (!parsedParams.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid place id", z.flattenError(parsedParams.error).fieldErrors);
    return;
  }
  const parsedBody = patchSavedPlaceBodySchema.safeParse(req.body);
  if (!parsedBody.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid request body", z.flattenError(parsedBody.error).fieldErrors);
    return;
  }
  const ownerUserId = req.user?.sub;
  if (!ownerUserId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }
  try {
    const service = tryCreatePlacesServiceFromRequestOr503(req, res);
    if (!service) return;
    const data = await service.patchSavedPlace(ownerUserId, parsedParams.data.placeId, parsedBody.data);
    sendSuccess(res, req, 200, data);
  } catch (err) {
    next(err);
  }
});

placesRouter.delete("/:placeId", async (req, res, next) => {
  const parsedParams = placeIdParamsSchema.safeParse(req.params);
  if (!parsedParams.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid place id", z.flattenError(parsedParams.error).fieldErrors);
    return;
  }
  const ownerUserId = req.user?.sub;
  if (!ownerUserId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }
  try {
    const service = tryCreatePlacesServiceFromRequestOr503(req, res);
    if (!service) return;
    await service.deleteSavedPlace(ownerUserId, parsedParams.data.placeId);
    sendNoContent(res);
  } catch (err) {
    next(err);
  }
});

/** "Been there": PUT marks the saved place visited, DELETE unmarks it. Both return the place. */
for (const method of ["put", "delete"] as const) {
  placesRouter[method]("/:placeId/visit", async (req, res, next) => {
    const parsedParams = placeIdParamsSchema.safeParse(req.params);
    if (!parsedParams.success) {
      sendError(res, req, 400, "VALIDATION_ERROR", "Invalid place id", z.flattenError(parsedParams.error).fieldErrors);
      return;
    }
    const ownerUserId = req.user?.sub;
    if (!ownerUserId) {
      sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
      return;
    }
    try {
      const service = tryCreatePlacesServiceFromRequestOr503(req, res);
      if (!service) return;
      const placeId = parsedParams.data.placeId;
      const data = method === "put" ? await service.markVisited(ownerUserId, placeId) : await service.clearVisited(ownerUserId, placeId);
      sendSuccess(res, req, 200, data);
    } catch (err) {
      next(err);
    }
  });
}

placesRouter.get("/nearby", async (req, res, next) => {
  const ownerUserId = req.user?.sub;
  if (!ownerUserId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }
  const parsedQuery = nearbyPlacesQuerySchema.safeParse({
    latitude: req.query["latitude"],
    longitude: req.query["longitude"],
    radius_m: req.query["radius_m"],
    limit: req.query["limit"],
    cursor: typeof req.query["cursor"] === "string" ? req.query["cursor"] : undefined,
    category: typeof req.query["category"] === "string" ? req.query["category"] : undefined,
  });
  if (!parsedQuery.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid query", z.flattenError(parsedQuery.error).fieldErrors);
    return;
  }
  try {
    const service = tryCreatePlacesServiceFromRequestOr503(req, res);
    if (!service) return;
    const result = await service.listNearbyPlaces(ownerUserId, parsedQuery.data);
    sendSuccess(res, req, 200, result.data, result.pagination);
  } catch (err) {
    next(err);
  }
});

placesRouter.get("/:placeId", async (req, res, next) => {
  const parsedParams = placeIdParamsSchema.safeParse(req.params);
  if (!parsedParams.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid place id", z.flattenError(parsedParams.error).fieldErrors);
    return;
  }
  const ownerUserId = req.user?.sub;
  if (!ownerUserId) {
    sendError(res, req, 401, "UNAUTHORIZED", "Unauthorized");
    return;
  }
  try {
    const service = tryCreatePlacesServiceFromRequestOr503(req, res);
    if (!service) return;
    const data = await service.getSavedPlace(ownerUserId, parsedParams.data.placeId);
    sendSuccess(res, req, 200, data);
  } catch (err) {
    next(err);
  }
});

placesRouter.get("/:placeId/menu", async (req, res, next) => {
  const parsedParams = placeIdParamsSchema.safeParse(req.params);
  if (!parsedParams.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid placeId");
    return;
  }
  try {
    const db = createSupabaseServiceClient();
    // place_menus table is added by migration 20261120120000; the generated types don't
    // include it yet, so we bypass the type layer with `from<string, any>(...)`.
    const { data: menus } = await (db as any)
      .from("place_menus")
      .select("id, source_url, source_type, menu_type, language, status, menu_categories(id, name, name_en, description, description_en, image_url, sort_order, menu_items(id, name, name_en, description, description_en, price, currency, image_url, is_available, sort_order, tags, portion_info))")
      .eq("place_id", parsedParams.data.placeId)
      .eq("status", "done")
      .order("menu_type");
    sendSuccess(res, req, 200, menus ?? []);
  } catch (err) {
    next(err);
  }
});
