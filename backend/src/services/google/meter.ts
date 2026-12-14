import { config } from "../../config.js";
import { createSupabaseServiceClient } from "../../db/supabaseClient.js";
import { rootLogger } from "../../lib/logger.js";
import { SupabaseGoogleApiMeter, UNMETERED, type GoogleApiMeter } from "./usage.js";

let meter: GoogleApiMeter | undefined;

/** One for the process, shared by every Google client. Without SUPABASE_SECRET_KEY nothing is counted. */
export function googleApiMeter(): GoogleApiMeter {
  if (meter) return meter;
  meter = config.supabaseSecretKey
    ? new SupabaseGoogleApiMeter(createSupabaseServiceClient(), rootLogger.child({ module: "google-usage" }))
    : UNMETERED;
  return meter;
}
