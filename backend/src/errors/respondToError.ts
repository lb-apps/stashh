import { isAppHttpError } from "./appHttpError.js";
import { isPostgrestError, mapSupabaseErrorToHttp } from "./supabaseHttp.js";

/** What Express's body parsers throw: a body too large, cut off or malformed, with its own 4xx status. */
function isBodyError(error: unknown): error is Error & { status: number; type: string } {
  if (!(error instanceof Error)) return false;
  const { status, type } = error as { status?: unknown; type?: unknown };
  return typeof type === "string" && typeof status === "number" && status >= 400 && status < 500;
}

export function respondToError(
  error: unknown,
  requestId: string,
): { status: number; body: Record<string, unknown> } {
  if (isAppHttpError(error)) {
    return {
      status: error.status,
      body: {
        ok: false,
        data: null,
        meta: { request_id: requestId, pagination: null },
        error: {
          code: error.errorCode,
          message: error.message,
          details: error.details ?? null,
        },
      },
    };
  }
  if (isBodyError(error)) {
    return {
      status: error.status,
      body: {
        ok: false,
        data: null,
        meta: { request_id: requestId, pagination: null },
        error: {
          code: error.status === 413 ? "BODY_TOO_LARGE" : "INVALID_BODY",
          message: error.status === 413 ? "The request body is too large" : "The request body could not be read",
          details: null,
        },
      },
    };
  }
  if (isPostgrestError(error)) {
    const mapped = mapSupabaseErrorToHttp(error);
    return {
      status: mapped.status,
      body: {
        ok: false,
        data: null,
        meta: { request_id: requestId, pagination: null },
        error: {
          code: mapped.body.error_code,
          message: mapped.body.error,
          details: null,
        },
      },
    };
  }
  return {
    status: 500,
    body: {
      ok: false,
      data: null,
      meta: { request_id: requestId, pagination: null },
      error: {
        code: "INTERNAL",
        message: "Internal server error",
        details: null,
      },
    },
  };
}
