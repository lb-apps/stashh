import { z } from "zod";
import { commonErrorResponses, errorEnvelopeSchema, registry, successEnvelope } from "../../lib/openapi.js";
import { redeemSignInLinkBodySchema } from "./types.js";

registry.registerPath({
  method: "post",
  path: "/auth/sign-in-links/redeem",
  tags: ["Auth"],
  summary: "Sign in with a DM link",
  description: `For the iOS app: exchanges the \`code\` of a personal link (\`https://stashh.me/app/a/<code>\`) for a Supabase magic-link token. The app then calls \`verifyOTP(tokenHash:type:)\` and has a session. No bearer token: the code is the credential.

The token expires with Supabase's OTP lifetime (one hour by default), so exchange it right away.`,
  security: [],
  request: { body: { content: { "application/json": { schema: redeemSignInLinkBodySchema.openapi("SignInWithLinkBody") } } } },
  responses: {
    200: {
      description: "Token for verifyOTP",
      content: {
        "application/json": {
          schema: successEnvelope(z.object({ token_hash: z.string(), type: z.literal("magiclink") }).openapi("SignInToken"), "SignInWithLink"),
        },
      },
    },
    400: commonErrorResponses[400],
    410: {
      description: "`SIGN_IN_LINK_INVALID`: no such link, or its owner was erased",
      content: { "application/json": { schema: errorEnvelopeSchema } },
    },
    429: {
      description: "`RATE_LIMIT`: too many attempts from this address this minute",
      content: { "application/json": { schema: errorEnvelopeSchema } },
    },
    500: commonErrorResponses[500],
  },
});
