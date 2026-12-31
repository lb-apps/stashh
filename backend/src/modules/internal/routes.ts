import { Router } from "express";
import { z } from "zod";
import { sendAccepted, sendCreated, sendError, sendNoContent, sendSuccess } from "../../http/response.js";
import { createChannelIdentityService } from "../identities/factory.js";
import {
  channelIdentityParamsSchema,
  channelProfileSchema,
  channelProviderSchema,
  resolveChannelIdentityBodySchema,
  staleChannelIdentitiesQuerySchema,
} from "../identities/types.js";
import { rootLogger } from "../../lib/logger.js";
import { assistantRouter } from "../assistant/routes.js";
import { createBillingRepository, createBillingService } from "../billing/factory.js";
import { opsRouter } from "../ops/routes.js";
import { createRecognitionServiceWithServiceRole } from "../recognitions/factory.js";
import { presentAcceptedRecognition, presentRecognition } from "../recognitions/presenter.js";
import { createInternalRecognitionRequestSchema, toRecognitionSource } from "../recognitions/types.js";
import { createSignInLinkService } from "../sign-in-links/factory.js";
import { redeemSignInLinkForClientBodySchema } from "../sign-in-links/types.js";

/**
 * Service-to-service API for trusted channel adapters (the Instagram DM service).
 *
 * Mounted behind service-token auth, never user JWTs. Runs with the service-role
 * database client, so every recognition route is scoped by the `userId` in its path —
 * the same owner filter the public API derives from the JWT.
 */
export const internalRouter = Router();

internalRouter.use("/ops", opsRouter);
internalRouter.use("/users/:userId/assistant", assistantRouter);

const userParamsSchema = z.object({ userId: z.uuid("userId must be a UUID") });
const userRecognitionParamsSchema = userParamsSchema.extend({
  id: z.uuid("Recognition id must be a UUID"),
});
const idempotencyKeySchema = z.string().trim().min(1).max(255);

// ── Channel identities ──────────────────────────────────────────────────────

/** Identities whose profile is missing or stale, for the channel to refresh. */
internalRouter.get("/channel-identities/:provider", async (req, res, next) => {
  const provider = channelProviderSchema.safeParse(req.params.provider);
  const query = staleChannelIdentitiesQuerySchema.safeParse(req.query);
  if (!provider.success || !query.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid request", {
      ...(provider.success ? {} : { provider: ["Unknown provider"] }),
      ...(query.success ? {} : z.flattenError(query.error).fieldErrors),
    });
    return;
  }

  try {
    const externalIds = await createChannelIdentityService().listProfileStale(provider.data, {
      syncedBefore: query.data.synced_before,
      after: query.data.after,
      limit: query.data.limit,
    });
    sendSuccess(res, req, 200, { external_ids: externalIds });
  } catch (error) {
    next(error);
  }
});

/** Resolve-or-create the Stashh user behind a channel identity, recording its profile if sent. Idempotent. */
internalRouter.put("/channel-identities/:provider/:externalId", async (req, res, next) => {
  const params = channelIdentityParamsSchema.safeParse(req.params);
  const body = resolveChannelIdentityBodySchema.safeParse(req.body ?? {});
  if (!params.success || !body.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid channel identity", {
      ...(params.success ? {} : z.flattenError(params.error).fieldErrors),
      ...(body.success ? {} : z.flattenError(body.error).fieldErrors),
    });
    return;
  }

  try {
    const identity = await createChannelIdentityService().resolve(params.data.provider, params.data.externalId, body.data.profile);
    sendSuccess(res, req, identity.created ? 201 : 200, {
      provider: identity.provider,
      external_id: identity.externalId,
      user_id: identity.userId,
      created: identity.created,
    });
  } catch (error) {
    next(error);
  }
});

/** Refresh the profile of an existing channel identity. Never creates one: `404` when unknown. */
internalRouter.put("/channel-identities/:provider/:externalId/profile", async (req, res, next) => {
  const params = channelIdentityParamsSchema.safeParse(req.params);
  const body = channelProfileSchema.safeParse(req.body);
  if (!params.success || !body.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid profile", {
      ...(params.success ? {} : z.flattenError(params.error).fieldErrors),
      ...(body.success ? {} : z.flattenError(body.error).fieldErrors),
    });
    return;
  }

  try {
    const updated = await createChannelIdentityService().updateProfile(params.data.provider, params.data.externalId, body.data);
    if (!updated) {
      sendError(res, req, 404, "NOT_FOUND", "Channel identity not found");
      return;
    }
    sendNoContent(res);
  } catch (error) {
    next(error);
  }
});

/**
 * Erase the user behind a channel identity and everything they own, their RevenueCat customer
 * included. Idempotent: if RevenueCat fails, the call fails and a retry finishes the job.
 */
internalRouter.delete("/channel-identities/:provider/:externalId", async (req, res, next) => {
  const params = channelIdentityParamsSchema.safeParse(req.params);
  if (!params.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid channel identity", z.flattenError(params.error).fieldErrors);
    return;
  }

  try {
    const { userId, erased } = await createChannelIdentityService().erase(params.data.provider, params.data.externalId);
    await createBillingService().eraseRevenueCatCustomer(userId);
    sendSuccess(res, req, 200, { user_id: userId, erased });
  } catch (error) {
    next(error);
  }
});

// ── Recognitions on behalf of a user ────────────────────────────────────────

internalRouter.post("/users/:userId/recognitions", async (req, res, next) => {
  const params = userParamsSchema.safeParse(req.params);
  const body = createInternalRecognitionRequestSchema.safeParse(req.body);
  const rawKey = req.get("idempotency-key");
  const idempotencyKey = rawKey === undefined ? undefined : idempotencyKeySchema.safeParse(rawKey);

  if (!params.success || !body.success || idempotencyKey?.success === false) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid request", {
      ...(params.success ? {} : z.flattenError(params.error).fieldErrors),
      ...(body.success ? {} : z.flattenError(body.error).fieldErrors),
      ...(idempotencyKey?.success === false ? { "Idempotency-Key": ["Must be 1–255 characters"] } : {}),
    });
    return;
  }

  try {
    const task = await createRecognitionServiceWithServiceRole().enqueueRecognition({
      ownerUserId: params.data.userId,
      source: toRecognitionSource(body.data),
      // A channel has no "Add places" step: what it finds goes straight into the person's library.
      options: { auto_save: true },
      idempotencyKey: idempotencyKey?.data,
    });
    sendAccepted(res, req, presentAcceptedRecognition(task));
  } catch (error) {
    next(error);
  }
});

internalRouter.get("/users/:userId/recognitions/:id", async (req, res, next) => {
  const params = userRecognitionParamsSchema.safeParse(req.params);
  if (!params.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid path", z.flattenError(params.error).fieldErrors);
    return;
  }

  try {
    const recognition = await createRecognitionServiceWithServiceRole().getRecognition(
      params.data.id,
      params.data.userId,
    );
    if (!recognition) {
      sendError(res, req, 404, "NOT_FOUND", "Recognition not found");
      return;
    }
    sendSuccess(res, req, 200, presentRecognition(recognition));
  } catch (error) {
    next(error);
  }
});

// ── Plan and credits ────────────────────────────────────────────────────────

/** The person's plan, allowance, credits and tasks, for the channel to quote. */
internalRouter.get("/users/:userId/billing", async (req, res, next) => {
  const params = userParamsSchema.safeParse(req.params);
  if (!params.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid path", z.flattenError(params.error).fieldErrors);
    return;
  }

  try {
    sendSuccess(res, req, 200, await createBillingService().status(params.data.userId));
  } catch (error) {
    next(error);
  }
});

/** Each plan's daily allowance as the settings give it now, for the public pricing page. */
internalRouter.get("/billing/plans", async (req, res, next) => {
  try {
    const settings = await createBillingRepository().settings();
    sendSuccess(res, req, 200, {
      plan_limits: { free: settings.freeDailyAnalyses, premium: settings.premiumDailyAnalyses },
    });
  } catch (error) {
    next(error);
  }
});

// ── Web sign-in links ───────────────────────────────────────────────────────

/** A personal link to the web app, for the channel to send to `userId`. */
internalRouter.post("/users/:userId/sign-in-links", async (req, res, next) => {
  const params = userParamsSchema.safeParse(req.params);
  if (!params.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid path", z.flattenError(params.error).fieldErrors);
    return;
  }

  try {
    sendCreated(res, req, await createSignInLinkService().mint(params.data.userId));
  } catch (error) {
    next(error);
  }
});

/** Returns a magic-link token for a link's owner, which the web app turns into a session. */
internalRouter.post("/sign-in-links/redeem", async (req, res, next) => {
  const body = redeemSignInLinkForClientBodySchema.safeParse(req.body);
  if (!body.success) {
    sendError(res, req, 400, "VALIDATION_ERROR", "Invalid request body", z.flattenError(body.error).fieldErrors);
    return;
  }

  try {
    const redeemed = await createSignInLinkService().redeem(body.data.code);
    if (!redeemed) {
      sendError(res, req, 410, "SIGN_IN_LINK_INVALID", "This sign-in link is invalid");
      return;
    }
    // Coming to the web app earns its task's credits once. A failed grant never blocks the sign-in.
    const reward =
      body.data.client === "web"
        ? await createBillingService()
            .rewardFirstWebVisit(redeemed.user_id)
            .catch((error: unknown) => {
              rootLogger.warn({ err: error, userId: redeemed.user_id }, "first web visit reward not granted");
              return null;
            })
        : null;
    sendSuccess(res, req, 200, { ...redeemed, reward });
  } catch (error) {
    next(error);
  }
});
