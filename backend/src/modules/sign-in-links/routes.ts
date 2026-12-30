import { Router } from "express";
import { z } from "zod";
import { sendError, sendSuccess } from "../../http/response.js";
import type { SignInLinkService } from "./service.js";
import { redeemSignInLinkBodySchema } from "./types.js";

/**
 * Sign-in for the iOS app, which has no server of its own to hold a service token: it redeems the
 * link it was opened with (or the one pasted into it) here. The code is the credential, 24 random
 * bytes, so there is nothing to guess; the caller's rate limit only bounds the load.
 *
 * Unlike the web's redeem (`/internal/v1/sign-in-links/redeem`) it grants no "first visit to the
 * web app" credits.
 */
export function createSignInLinksRouter(createService: () => Pick<SignInLinkService, "redeem">): Router {
  const router = Router();

  router.post("/redeem", async (req, res, next) => {
    // A signed-in session is on its way: no cache may keep the token.
    res.set("Cache-Control", "no-store");
    const body = redeemSignInLinkBodySchema.safeParse(req.body);
    if (!body.success) {
      sendError(res, req, 400, "VALIDATION_ERROR", "Invalid request body", z.flattenError(body.error).fieldErrors);
      return;
    }

    try {
      const redeemed = await createService().redeem(body.data.code);
      if (!redeemed) {
        sendError(res, req, 410, "SIGN_IN_LINK_INVALID", "This sign-in link is invalid");
        return;
      }
      sendSuccess(res, req, 200, { token_hash: redeemed.token_hash, type: redeemed.type });
    } catch (error) {
      next(error);
    }
  });

  return router;
}
