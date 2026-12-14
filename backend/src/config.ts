import "dotenv/config";
import { z } from "zod";

const envSchema = z.object({
  /** Every model call goes through OpenRouter (https://openrouter.ai/keys). */
  OPENROUTER_API_KEY: z.string().min(1, "OPENROUTER_API_KEY is required"),
  /** Video-capable model with structured output support, as an OpenRouter model id. */
  OPENROUTER_MODEL: z.string().min(1).default("google/gemini-3.8-flash"),
  /** Speech-to-text model for a video's audio; its transcript is the one a result keeps. The model
   *  must accept the OpenAI `/audio/transcriptions` shape. */
  WHISPER_MODEL: z.string().min(1).default("openai/whisper-large-v3-turbo"),
  /** Text model that ties a result's transcript and caption to the places it found (and, next,
   *  digests a place's evidence). Needs structured output; it reads text only. */
  RECOGNITION_TEXT_MODEL: z.string().min(1).default("google/gemini-3.8-flash"),
  /**
   * The DM assistant's model, as an OpenRouter model id. Needs tool calling with a forced
   * tool choice (`tool_choice: required`): Haiku 5.5 and GPT-6 Luna take it; Opus 5.5 and
   * Sonnet 5.5 reject forced tool use.
   */
  ASSISTANT_MODEL: z.string().min(1).default("anthropic/claude-haiku-5.5"),
  /** Most model calls in one assistant turn before a fixed fallback reply is sent. */
  ASSISTANT_MAX_STEPS: z.coerce.number().int().min(1).max(12).default(6),
  /** Assistant turns one sender gets per rolling 24 hours; above it a fixed line, no model call. */
  ASSISTANT_DAILY_TURN_CAP: z.coerce.number().int().min(1).default(60),
  /**
   * Whether the assistant offers next-step quick replies under its answers ("Haritamı aç",
   * list names). Off by the owner's call (2026-11-04): people write what they want. Confirm /
   * cancel chips before something irreversible stay either way.
   */
  ASSISTANT_SUGGESTED_REPLIES: z.enum(["on", "off"]).default("off"),
  GOOGLE_PLACES_API_KEY: z.string().min(1, "GOOGLE_PLACES_API_KEY is required"),
  PORT: z.coerce.number().default(3000),
  LOG_LEVEL: z.enum(["fatal", "error", "warn", "info", "debug", "trace"]).default("info"),
  SUPABASE_URL: z.url("SUPABASE_URL is required"),
  /** Dashboard publishable key (`sb_publishable_...`). Preferred. */
  SUPABASE_PUBLISHABLE_KEY: z.string().optional(),
  /** Legacy anon JWT key — same privilege class as publishable during migration. */
  SUPABASE_ANON_KEY: z.string().optional(),
  /** Elevated key for server-only jobs (`sb_secret_...`). Bypasses RLS; never expose to clients. */
  SUPABASE_SECRET_KEY: z.string().optional(),
  DEV_TEST_EMAIL: z.email().optional(),
  DEV_TEST_PASSWORD: z.string().optional(),
  RECOGNITIONS_WORKER_CONCURRENCY: z.coerce.number().int().min(1).default(2),
  RECOGNITIONS_CLAIM_BATCH_SIZE: z.coerce.number().int().min(1).default(2),
  RECOGNITIONS_MAX_RETRIES: z.coerce.number().int().min(0).default(3),
  RECOGNITIONS_POLL_MIN_MS: z.coerce.number().int().min(500).default(1500),
  /** Max sleep when idle if Realtime wake is missed (fallback polling). */
  RECOGNITIONS_POLL_MAX_MS: z.coerce.number().int().min(1000).default(5000),
  RECOGNITIONS_CLAIM_TIMEOUT_MS: z.coerce.number().int().min(60000).default(900000),
  RECOGNITIONS_RECOVERY_SCAN_INTERVAL_MS: z.coerce.number().int().min(5000).default(30000),
  /** Most carousel slides the model reads for one post (Instagram allows 20); the rest are dropped. */
  RECOGNITIONS_MAX_MEDIA: z.coerce.number().int().min(1).default(20),
  /** Most media bytes sent to the model for one post; slides past the budget are dropped. */
  RECOGNITIONS_MAX_MEDIA_BYTES: z.coerce.number().int().min(1_000_000).default(40_000_000),
  PLACE_THUMBNAILS_BUCKET: z.string().default("place-thumbnails"),
  /**
   * A place's Google data is refreshed when someone looks at it (`modules/places/refresh.ts`), in
   * two tiers: basics (Place Details Pro: name, status, category, address, location) for the places
   * a list shows; details (Enterprise: rating, hours, phone, website) for the place screen.
   */
  PLACE_BASICS_STALE_DAYS: z.coerce.number().int().min(1).default(7),
  PLACE_DETAILS_STALE_DAYS: z.coerce.number().int().min(1).default(90),
  /**
   * Calls a month (Google's month: US Pacific) that Stashh's background work stays inside, per Google
   * SKU, counting every call of that SKU, including the ones made for people (`google_api_usage`).
   * Once a SKU's month reaches its limit, its background work waits for the 1st: the basics refresh
   * (Pro), the details refresh (Enterprise), a partner's photo fill (Photos). What people see never
   * stops. The defaults are Google's free monthly allowances; 0 turns that background work off.
   */
  GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_PRO: z.coerce.number().int().min(0).default(5000),
  GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_ENTERPRISE: z.coerce.number().int().min(0).default(1000),
  GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_PHOTOS: z.coerce.number().int().min(0).default(1000),
  /** Most places one response refreshes; 0 turns the list refresh off. */
  PLACE_REFRESH_MAX_PER_RESPONSE: z.coerce.number().int().min(0).default(20),
  /** Photos a place shows (Google lists up to 10), the venue's own first; kept once shown. */
  PLACE_PHOTOS_MAX: z.coerce.number().int().min(1).max(10).default(8),
  PLACE_PHOTOS_BUCKET: z.string().default("place-photos"),
  /**
   * A partner's places (`/partner/v1/places`): details refresh when older than this, instead of
   * PLACE_DETAILS_STALE_DAYS, inside the same Enterprise limit. Their photos are kept without a view
   * (a partner's pages are built, not scrolled), inside the Photos limit.
   */
  PLACE_PARTNER_DETAILS_STALE_DAYS: z.coerce.number().int().min(1).default(30),
  /**
   * Bearer tokens accepted on `/internal/v1` (service-to-service), comma-separated so a
   * token can be rotated without downtime. Each ≥ 32 chars. Unset → internal API disabled.
   */
  INTERNAL_API_TOKENS: z
    .string()
    .optional()
    .transform((value) => (value ?? "").split(",").map((t) => t.trim()).filter(Boolean))
    .refine((tokens) => tokens.every((t) => t.length >= 32), "Each INTERNAL_API_TOKENS entry must be ≥ 32 chars"),
  /**
   * Bearer tokens accepted on `/partner/v1` (a partner site's server, MYD Guides), comma-separated
   * for rotation, each ≥ 32 chars. A separate credential from INTERNAL_API_TOKENS: neither opens the
   * other's routes. Unset → partner API disabled.
   */
  PARTNER_API_TOKENS: z
    .string()
    .optional()
    .transform((value) => (value ?? "").split(",").map((t) => t.trim()).filter(Boolean))
    .refine((tokens) => tokens.every((t) => t.length >= 32), "Each PARTNER_API_TOKENS entry must be ≥ 32 chars"),
  /**
   * Domain for the reserved, never-mailed addresses that back channel-identity users
   * (Supabase Auth requires an email or phone on every user). Must be a domain we own.
   */
  CHANNEL_IDENTITY_EMAIL_DOMAIN: z.string().default("identities.stashh.me"),
  /**
   * Browser origins allowed to call the API (the web app), comma-separated and exact:
   * scheme, host and port. Every other origin gets no CORS headers, so a browser blocks it.
   */
  WEB_ORIGINS: z
    .string()
    .default("https://stashh.me,https://www.stashh.me,http://localhost:3001")
    .transform((value) => value.split(",").map((origin) => origin.trim().replace(/\/$/, "")).filter(Boolean)),
  /**
   * RevenueCat, the source of truth for purchases. The project id as API v2 names it and a v2
   * secret key (customers read_write for erasing, subscriptions read for syncing); both set, or
   * purchases are off and `/billing/sync` answers `503`. The key never leaves the server.
   */
  REVENUECAT_PROJECT_ID: z.string().optional(),
  REVENUECAT_SECRET_KEY: z.string().optional(),
  /** The exact `Authorization` value RevenueCat sends with each webhook (set in its dashboard). Unset → webhook `503`. */
  REVENUECAT_WEBHOOK_AUTH: z
    .string()
    .optional()
    .transform((value) => value?.trim() || undefined)
    .refine((value) => value === undefined || value.length >= 32, "REVENUECAT_WEBHOOK_AUTH must be ≥ 32 chars"),
  /** Store environments whose subscriptions grant Premium: production only, unless sandbox is being tested. */
  REVENUECAT_ENVIRONMENTS: z
    .string()
    .default("production")
    .transform((value) => value.split(",").map((env) => env.trim()).filter(Boolean))
    .pipe(z.array(z.enum(["sandbox", "production"])).min(1)),
  /** The web app's base URL; DM sign-in links open `<WEB_APP_URL>/a/<code>`. */
  WEB_APP_URL: z
    .url()
    .default("https://stashh.me/app")
    .transform((value) => value.replace(/\/$/, "")),
  MENU_SERVICE_URL: z.url().optional(),
  MENU_SERVICE_TOKEN: z.string().min(32).optional(),
  /**
   * Instagram `sessionid` cookie value. When set, the scraper sends it with page requests so
   * Instagram returns full HTML with progressive (muxed) video URLs instead of an empty shell
   * or DASH video-only segments. Without it, most reels download without audio.
   */
  INSTAGRAM_SESSION_ID: z.string().optional(),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  console.error("❌ Invalid environment variables:");
  console.error(z.flattenError(parsed.error).fieldErrors);
  process.exit(1);
}

const raw = parsed.data;

function trimOrUndefined(value: string | undefined): string | undefined {
  const trimmed = value?.trim();
  return trimmed && trimmed.length > 0 ? trimmed : undefined;
}

const supabasePublishableKey =
  trimOrUndefined(raw.SUPABASE_PUBLISHABLE_KEY) ??
  trimOrUndefined(raw.SUPABASE_ANON_KEY);

const supabaseSecretKey = trimOrUndefined(raw.SUPABASE_SECRET_KEY);

const revenueCatProjectId = trimOrUndefined(raw.REVENUECAT_PROJECT_ID);
const revenueCatSecretKey = trimOrUndefined(raw.REVENUECAT_SECRET_KEY);

export const config = {
  ...raw,
  supabasePublishableKey,
  supabaseSecretKey,
  /** RevenueCat API access, or null while purchases are not set up. */
  revenueCat:
    revenueCatProjectId && revenueCatSecretKey
      ? { projectId: revenueCatProjectId, secretKey: revenueCatSecretKey, environments: new Set(raw.REVENUECAT_ENVIRONMENTS) }
      : null,
};

export type Config = typeof config;
