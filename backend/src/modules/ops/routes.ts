import { Router } from "express";
import { createSupabaseServiceClient } from "../../db/supabaseClient.js";
import { sendError, sendSuccess } from "../../http/response.js";
import { OpsRepository } from "./repository.js";
import { z } from "zod";
import { config } from "../../config.js";
import { apiMetrics } from "../../lib/api-metrics.js";
import type { GoogleSku } from "../../services/google/usage.js";
import { opsQuerySchema, resolveOpsRange } from "./types.js";
import { sendTestUserToken } from "./test-user-token.js";
import { billingOpsRouter } from "../billing/ops-routes.js";
import { ASSISTANT_PROMPT } from "../assistant/prompt.js";
import {
  AssistantSettingsRepository,
  assistantSettingsPatchSchema,
  defaultAssistantSettings,
  forgetAssistantSettings,
  type AssistantSettings,
} from "../assistant/settings.js";

const startedAt = new Date();

/**
 * What the recognition system is doing, for the local ops dashboard. Mounted under
 * `/internal/v1`, so it sits behind the service token like every internal route.
 */
export const opsRouter = Router();

opsRouter.get("/recognitions", async (req, res, next) => {
  const query = opsQuerySchema.safeParse(req.query);
  if (!query.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid range", z.flattenError(query.error).fieldErrors);
    return;
  }

  try {
    const range = resolveOpsRange(query.data.range);
    const repository = new OpsRepository(createSupabaseServiceClient());
    const [stats, dependencies, queue, recognitions] = await Promise.all([
      repository.recognitionStats(range),
      repository.dependencies(range),
      repository.liveQueue(),
      repository.recentRecognitions(),
    ]);
    sendSuccess(res, req, 200, {
      range: range.range,
      since: range.since.toISOString(),
      bucket: range.bucket,
      generated_at: new Date().toISOString(),
      stats,
      dependencies,
      queue,
      recognitions,
      // This instance only: API traffic since start, and how the worker is configured.
      process: {
        started_at: startedAt.toISOString(),
        memory_mb: Math.round(process.memoryUsage().rss / 1024 / 1024),
        worker_concurrency: config.RECOGNITIONS_WORKER_CONCURRENCY,
        model: config.OPENROUTER_MODEL,
        api: apiMetrics.snapshot(),
      },
    });
  } catch (error) {
    next(error);
  }
});

opsRouter.get("/recognitions/:id", async (req, res, next) => {
  const params = z.object({ id: z.uuid() }).safeParse(req.params);
  if (!params.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Recognition id must be a UUID");
    return;
  }
  try {
    const detail = await new OpsRepository(createSupabaseServiceClient()).recognitionDetail(params.data.id);
    if (!detail) {
      sendError(res, req, 404, "NOT_FOUND", "Recognition not found");
      return;
    }
    sendSuccess(res, req, 200, detail);
  } catch (error) {
    next(error);
  }
});

/** The test user's token, so the ops dashboard's link tester calls the public API as the app does. */
opsRouter.get("/test-user-token", sendTestUserToken);

// ── Plans and credits ───────────────────────────────────────────────────────

opsRouter.use("/billing", billingOpsRouter);

// ── Google place data ───────────────────────────────────────────────────────

/**
 * Google API calls per month and SKU, as Google bills them, against the monthly limits Stashh's
 * background work stays inside (this process's config), and the places to look at by hand. Months,
 * not a range: the page ignores `range`.
 */
opsRouter.get("/places", async (req, res, next) => {
  try {
    const stats = await new OpsRepository(createSupabaseServiceClient()).googlePlacesStats();
    sendSuccess(res, req, 200, {
      generated_at: new Date().toISOString(),
      limits: googleMonthlyLimits(),
      stats,
    });
  } catch (error) {
    next(error);
  }
});

/** The SKUs Stashh holds to a monthly limit, and the limit; the others are counted only. */
function googleMonthlyLimits(): Partial<Record<GoogleSku, number>> {
  return {
    place_details_pro: config.GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_PRO,
    place_details_enterprise: config.GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_ENTERPRISE,
    place_details_photos: config.GOOGLE_MONTHLY_LIMIT_PLACE_DETAILS_PHOTOS,
  };
}

// ── The DM assistant ────────────────────────────────────────────────────────

opsRouter.get("/assistant", async (req, res, next) => {
  const query = opsQuerySchema.safeParse(req.query);
  if (!query.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid range", z.flattenError(query.error).fieldErrors);
    return;
  }

  try {
    const range = resolveOpsRange(query.data.range);
    const repository = new OpsRepository(createSupabaseServiceClient());
    const [stats, turns] = await Promise.all([repository.assistantStats(range), repository.recentAssistantTurns()]);
    sendSuccess(res, req, 200, {
      range: range.range,
      since: range.since.toISOString(),
      bucket: range.bucket,
      generated_at: new Date().toISOString(),
      stats,
      turns,
    });
  } catch (error) {
    next(error);
  }
});

opsRouter.get("/assistant/turns/:id", async (req, res, next) => {
  const params = z.object({ id: z.uuid() }).safeParse(req.params);
  if (!params.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Turn id must be a UUID");
    return;
  }
  try {
    const detail = await new OpsRepository(createSupabaseServiceClient()).assistantTurnDetail(params.data.id);
    if (!detail) {
      sendError(res, req, 404, "NOT_FOUND", "Assistant turn not found");
      return;
    }
    sendSuccess(res, req, 200, detail);
  } catch (error) {
    next(error);
  }
});

/** The settings as the dashboard shows them, with the shipped prompt beside the owner's. */
function presentSettings(settings: AssistantSettings) {
  return {
    model: settings.model,
    system_prompt: settings.systemPrompt,
    default_prompt: ASSISTANT_PROMPT,
    max_steps: settings.maxSteps,
    daily_turn_cap: settings.dailyTurnCap,
    suggested_replies: settings.suggestedReplies,
    enabled: settings.enabled,
    updated_at: settings.updatedAt,
  };
}

opsRouter.get("/assistant/settings", async (req, res, next) => {
  try {
    const settings = (await new AssistantSettingsRepository(createSupabaseServiceClient()).get()) ?? defaultAssistantSettings();
    sendSuccess(res, req, 200, presentSettings(settings));
  } catch (error) {
    next(error);
  }
});

/** Changes one or more settings; the next turn runs with them. */
opsRouter.put("/assistant/settings", async (req, res, next) => {
  const body = assistantSettingsPatchSchema.safeParse(req.body);
  if (!body.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid settings", z.flattenError(body.error).fieldErrors);
    return;
  }
  try {
    const settings = await new AssistantSettingsRepository(createSupabaseServiceClient()).update(body.data);
    forgetAssistantSettings();
    sendSuccess(res, req, 200, presentSettings(settings));
  } catch (error) {
    next(error);
  }
});
