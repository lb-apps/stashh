import type { Request, Response } from "express";
import { createSupabaseClientForRequest, createSupabaseServiceClient } from "../../db/supabaseClient.js";
import { sendError } from "../../http/response.js";
import { config } from "../../config.js";
import { rootLogger } from "../../lib/logger.js";
import { GooglePlacesClient } from "../../services/google/google-places-client.js";
import { GooglePhotoMediaClient } from "../../services/google/google-photo-media-client.js";
import { googleApiMeter } from "../../services/google/meter.js";
import { RecognitionRepository } from "../recognitions/repository.js";
import { PlacePhotos, SupabasePlacePhotoStore } from "./photos.js";
import { NO_REFRESH, PlaceRefresher } from "./refresh.js";
import { PlacesRepository } from "./repository.js";
import { PlacesService, type PlaceGoogleData } from "./service.js";

const placesLog = rootLogger.child({ module: "places" });

let googleData: PlaceGoogleData | undefined;

/**
 * The refresher and the photo strip: one for the process, shared by every places service and the
 * partner API. They write canonical places and kept photos with the service role, whoever asked.
 * Without SUPABASE_SECRET_KEY nothing is refreshed or kept, and photos come live from Google as before.
 */
export function placeGoogleData(): PlaceGoogleData {
  if (googleData) return googleData;
  const google = new GooglePlacesClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter(), placesLog);
  const media = new GooglePhotoMediaClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter(), placesLog);
  if (!config.supabaseSecretKey) {
    googleData = { refresher: NO_REFRESH, photos: new PlacePhotos(google, media, null, config.PLACE_PHOTOS_MAX, placesLog) };
    return googleData;
  }
  const serviceSb = createSupabaseServiceClient();
  const repo = new PlacesRepository(serviceSb, serviceSb);
  const store = new SupabasePlacePhotoStore(repo, serviceSb, config.PLACE_PHOTOS_BUCKET, placesLog);
  const photos = new PlacePhotos(google, media, store, config.PLACE_PHOTOS_MAX, placesLog);
  const refresher = new PlaceRefresher(
    repo,
    google,
    photos,
    {
      basicsStaleDays: config.PLACE_BASICS_STALE_DAYS,
      basicsMonthlyLimit: config.GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_PRO,
      detailsStaleDays: config.PLACE_DETAILS_STALE_DAYS,
      detailsMonthlyLimit: config.GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_ENTERPRISE,
      partnerDetailsStaleDays: config.PLACE_PARTNER_DETAILS_STALE_DAYS,
      maxPerResponse: config.PLACE_REFRESH_MAX_PER_RESPONSE,
    },
    placesLog,
  );
  googleData = { refresher, photos };
  return googleData;
}

/**
 * Builds PlacesService with user-scoped + service-role Supabase (for canonical `places` writes).
 */
export function createPlacesServiceFromRequest(req: Request): PlacesService {
  const userSb = createSupabaseClientForRequest(req);
  const serviceSb = createSupabaseServiceClient();
  const googlePlacesClient = new GooglePlacesClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter(), placesLog);
  const googlePhotoMediaClient = new GooglePhotoMediaClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter(), placesLog);
  return new PlacesService(
    new PlacesRepository(userSb, serviceSb),
    new RecognitionRepository(userSb),
    googlePlacesClient,
    googlePhotoMediaClient,
    placeGoogleData(),
    placesLog,
  );
}

/**
 * User-scoped PlacesService (both DB clients use the JWT). Use only for ownership checks
 * and other operations that do not require service-role `places` writes — avoids requiring
 * SUPABASE_SECRET_KEY on the caller.
 */
export function createPlacesAuthOnlyServiceFromRequest(req: Request): PlacesService {
  const userSb = createSupabaseClientForRequest(req);
  const googlePlacesClient = new GooglePlacesClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter(), placesLog);
  const googlePhotoMediaClient = new GooglePhotoMediaClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter(), placesLog);
  return new PlacesService(
    new PlacesRepository(userSb, userSb),
    new RecognitionRepository(userSb),
    googlePlacesClient,
    googlePhotoMediaClient,
    placeGoogleData(),
    placesLog,
  );
}

/**
 * Service-role PlacesService for trusted server paths (the worker, scripts) that act for an
 * explicit owner. Every saved-place query filters by that owner, not by RLS.
 */
export function createPlacesServiceWithServiceRole(): PlacesService {
  const serviceSb = createSupabaseServiceClient();
  return new PlacesService(
    new PlacesRepository(serviceSb, serviceSb),
    new RecognitionRepository(serviceSb),
    new GooglePlacesClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter(), placesLog),
    new GooglePhotoMediaClient(config.GOOGLE_PLACES_API_KEY, googleApiMeter(), placesLog),
    placeGoogleData(),
    placesLog,
  );
}

/** Returns null and sends 503 if service-role Supabase is not configured. */
export function tryCreatePlacesServiceFromRequestOr503(req: Request, res: Response): PlacesService | null {
  try {
    return createPlacesServiceFromRequest(req);
  } catch {
    sendError(res, req, 503, "SERVICE_UNAVAILABLE", "Places service is not configured");
    return null;
  }
}
