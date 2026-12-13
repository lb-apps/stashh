import { config } from "../../config.js";
import { createSupabaseServiceClient } from "../../db/supabaseClient.js";
import { rootLogger } from "../../lib/logger.js";
import { placeGoogleData } from "../places/factory.js";
import { PlacesRepository } from "../places/repository.js";
import { PartnerPlacesService } from "./service.js";

let service: PartnerPlacesService | undefined;

/**
 * One for the process, so the photo fill runs one at a time. Reads and writes with the service role:
 * a partner has no Stashh user. Throws without SUPABASE_SECRET_KEY.
 */
export function partnerPlacesService(): PartnerPlacesService {
  if (service) return service;
  const serviceSb = createSupabaseServiceClient();
  const { refresher, photos } = placeGoogleData();
  service = new PartnerPlacesService(
    new PlacesRepository(serviceSb, serviceSb),
    refresher,
    photos,
    config.PLACE_PHOTO_FILL_DAILY_BUDGET,
    rootLogger.child({ module: "partner" }),
  );
  return service;
}
