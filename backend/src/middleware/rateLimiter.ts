import type { Request } from "express";
import { ipKeyGenerator, rateLimit } from "express-rate-limit";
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

/**
 * Who is calling, when there is no user to key by. In production every request arrives through the
 * Cloudflare tunnel, so the socket's address is the connector's; Cloudflare writes the person's own
 * into `CF-Connecting-IP`, replacing whatever the caller sent. An IPv6 network counts as one caller.
 */
export function callerKey(req: Pick<Request, "headers" | "ip">): string {
  const forwarded = req.headers["cf-connecting-ip"];
  const ip = (typeof forwarded === "string" && forwarded.trim()) || req.ip;
  return ip ? ipKeyGenerator(ip) : "unknown";
}

/**
 * Ceiling for signing in with a link, per address. A person needs one or two; a phone network's
 * shared address may carry a few people at once.
 */
export const signInRateLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 20,
  keyGenerator: callerKey,
  standardHeaders: "draft-7",
  legacyHeaders: false,
  handler: (req, res) => {
    sendError(res, req, 429, "RATE_LIMIT", "Too many requests, please slow down");
  },
});
