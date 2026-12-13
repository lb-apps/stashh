import rateLimit from "express-rate-limit";
import { sendError } from "../http/response.js";

export const apiRateLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  // requireAuth always runs first, so req.user.sub is always defined here
  keyGenerator: (req) => req.user?.sub ?? "unknown",
  validate: { keyGeneratorIpFallback: false },
  standardHeaders: "draft-7",
  legacyHeaders: false,
  handler: (req, res) => {
    sendError(res, req, 429, "RATE_LIMIT", "Too many requests, please slow down");
  },
});

/**
 * Ceiling for the internal API. Callers are trusted services, so this guards against a
 * runaway client loop rather than abuse; it is keyed by IP because there is no user.
 */
export const internalRateLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 600,
  standardHeaders: "draft-7",
  legacyHeaders: false,
  handler: (req, res) => {
    sendError(res, req, 429, "RATE_LIMIT", "Too many requests, please slow down");
  },
});

/**
 * Ceiling for the partner API, counted apart from the internal one. A partner's server rebuilds
 * its pages on a schedule, a few dozen reads at a time; keyed by IP because there is no user.
 */
export const partnerRateLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 120,
  standardHeaders: "draft-7",
  legacyHeaders: false,
  handler: (req, res) => {
    sendError(res, req, 429, "RATE_LIMIT", "Too many requests, please slow down");
  },
});
