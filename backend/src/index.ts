import express from "express";
import helmet from "helmet";
import http from "node:http";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { config } from "./config.js";
import { listsRouter } from "./modules/lists/routes.js";
import { libraryRouter } from "./modules/library/routes.js";
import { placesRouter } from "./modules/places/routes.js";
import { recognitionsRouter } from "./modules/recognitions/routes.js";
import { meRouter } from "./modules/me/routes.js";
import { billingRouter } from "./modules/billing/routes.js";
import { createBillingService } from "./modules/billing/factory.js";
import { createRevenueCatWebhook } from "./modules/billing/webhook.js";
import { rootLogger } from "./lib/logger.js";
import { requireAuth } from "./middleware/auth.js";
import { apiRateLimiter, internalRateLimiter, partnerRateLimiter, signInRateLimiter } from "./middleware/rateLimiter.js";
import { createSignInLinkService } from "./modules/sign-in-links/factory.js";
import { createSignInLinksRouter } from "./modules/sign-in-links/routes.js";
import { createServiceAuth } from "./middleware/serviceAuth.js";
import { internalRouter } from "./modules/internal/routes.js";
import { partnerRouter } from "./modules/partner/routes.js";
import { errorHandler } from "./middleware/errorHandler.js";
import { requestIdMiddleware } from "./http/requestId.js";
import { createCors } from "./http/cors.js";
import { apiMetrics, apiMetricsMiddleware } from "./lib/api-metrics.js";
import { sendSuccess, sendError } from "./http/response.js";
import { mountDocs } from "./docs.js";
import { sendTestUserToken } from "./modules/ops/test-user-token.js";

const app = express();

let server: http.Server | null = null;

/** Starts the HTTP server idempotently. */
export function startHttpServer(): http.Server {
  if (server) {
    return server;
  }
  server = app.listen(config.PORT, () => {
    rootLogger.info({ port: config.PORT }, "Stashh API started");
  });
  return server;
}

/** Stops accepting new connections; waits for existing connections to finish. */
export async function closeHttpServer(): Promise<void> {
  if (!server) return;
  const listening = server;
  server = null;
  await new Promise<void>((resolve, reject) => {
    listening.close((err) => (err ? reject(err) : resolve()));
  });
}

// The web app calls the API from the browser; every other origin stays blocked.
app.use(createCors(config.WEB_ORIGINS));
app.use(
  helmet({
    contentSecurityPolicy: false,
    crossOriginResourcePolicy: { policy: "cross-origin" },
  }),
);

app.use(express.json({ limit: "512kb" }));
app.use(requestIdMiddleware);
// API health for the ops dashboard; its own polling, health checks and docs are not traffic.
app.use(apiMetricsMiddleware(apiMetrics, (path) => /^\/(internal\/v1\/ops|health|docs|openapi)/.test(path)));

// Development only: the test-user token without a service token, for the web console
// (web/lib/backend.ts) and local tooling. 404 in production, where operator tools use
// GET /internal/v1/ops/test-user-token behind the service token.
app.get("/dev/token", async (req, res) => {
  if (process.env.NODE_ENV === "production") {
    sendError(res, req, 404, "NOT_FOUND", "Not found");
    return;
  }
  await sendTestUserToken(req, res);
});

// Health check — intentionally unprotected (for uptime probes)
app.get("/health", (req, res) => {
  sendSuccess(res, req, 200, { status: "ok", timestamp: new Date().toISOString() });
});

// ── Lists (protected + rate limited) ────────────────────────────────────────

app.use("/api/v1/lists", requireAuth, apiRateLimiter, listsRouter);

// ── Library summary (protected + rate limited) ─────────────────────────────

app.use("/api/v1/library", requireAuth, apiRateLimiter, libraryRouter);

// ── Places catalog (protected + rate limited) ──────────────────────────────

app.use("/api/v1/places", requireAuth, apiRateLimiter, placesRouter);

// ── Recognitions (protected + rate limited) ──────────────────────────────────

app.use("/api/v1/recognitions", requireAuth, apiRateLimiter, recognitionsRouter);

// ── Profile (protected + rate limited) ───────────────────────────────────────

app.use("/api/v1/me", requireAuth, apiRateLimiter, meRouter);

// ── Plan, allowance and credits (protected + rate limited) ──────────────────

app.use("/api/v1/billing", requireAuth, apiRateLimiter, billingRouter);

// ── Sign-in with a DM link, for the iOS app (no user yet: the link's code is the credential) ──

app.use("/api/v1/auth/sign-in-links", signInRateLimiter, createSignInLinksRouter(createSignInLinkService));

// ── Purchases: RevenueCat's webhook (its own Authorization value, never a user JWT) ──

app.post("/webhooks/revenuecat", createRevenueCatWebhook(config.REVENUECAT_WEBHOOK_AUTH, createBillingService));

// ── Internal API (service-to-service; service token, never user JWTs) ───────

if (config.INTERNAL_API_TOKENS.length > 0) {
  app.use("/internal/v1", createServiceAuth(config.INTERNAL_API_TOKENS), internalRateLimiter, internalRouter);
} else {
  rootLogger.info("internal API disabled — INTERNAL_API_TOKENS not set");
}

// ── Partner API (a partner site's server: raw place data; partner token, never a user JWT) ──

if (config.PARTNER_API_TOKENS.length > 0) {
  app.use("/partner/v1", createServiceAuth(config.PARTNER_API_TOKENS), partnerRateLimiter, partnerRouter);
} else {
  rootLogger.info("partner API disabled — PARTNER_API_TOKENS not set");
}

await mountDocs(app);

app.use(errorHandler);

function isMainModule(): boolean {
  const entry = process.argv[1];
  if (!entry) return false;
  return resolve(entry) === resolve(fileURLToPath(import.meta.url));
}

if (isMainModule()) {
  startHttpServer();

  let closing = false;
  const onSignal = () => {
    if (closing) return;
    closing = true;
    void closeHttpServer()
      .then(() => process.exit(0))
      .catch(() => process.exit(1));
  };
  process.once("SIGTERM", onSignal);
  process.once("SIGINT", onSignal);
}

export { app };
