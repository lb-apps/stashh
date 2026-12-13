import { Router, type Request, type Response } from "express";
import { z } from "zod";
import { sendError, sendSuccess } from "../../http/response.js";
import { partnerPlacesService } from "./factory.js";
import type { PartnerPlacesService } from "./service.js";
import { partnerBrowseQuerySchema, partnerPlacesQuerySchema } from "./types.js";

/** Mounted at `/partner/v1` behind the partner token (`PARTNER_API_TOKENS`). */
export const partnerRouter = Router();

function serviceOr503(req: Request, res: Response): PartnerPlacesService | null {
  try {
    return partnerPlacesService();
  } catch {
    sendError(res, req, 503, "SERVICE_UNAVAILABLE", "Places service is not configured");
    return null;
  }
}

function queryString(value: unknown): string | undefined {
  return typeof value === "string" ? value : undefined;
}

partnerRouter.get("/places", async (req, res, next) => {
  const parsed = partnerPlacesQuerySchema.safeParse({ ids: queryString(req.query["ids"]) });
  if (!parsed.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid query", z.flattenError(parsed.error).fieldErrors);
    return;
  }
  const service = serviceOr503(req, res);
  if (!service) return;
  try {
    const items = await service.getPlaces(parsed.data.ids);
    sendSuccess(res, req, 200, { items });
  } catch (err) {
    next(err);
  }
});

partnerRouter.get("/places/browse", async (req, res, next) => {
  const parsed = partnerBrowseQuerySchema.safeParse({
    latitude: req.query["latitude"],
    longitude: req.query["longitude"],
    radius_m: req.query["radius_m"],
    category: queryString(req.query["category"]),
    sort: req.query["sort"],
    limit: req.query["limit"],
    cursor: queryString(req.query["cursor"]),
  });
  if (!parsed.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid query", z.flattenError(parsed.error).fieldErrors);
    return;
  }
  const service = serviceOr503(req, res);
  if (!service) return;
  try {
    const result = await service.browse(parsed.data);
    sendSuccess(res, req, 200, { items: result.data }, result.pagination);
  } catch (err) {
    next(err);
  }
});
