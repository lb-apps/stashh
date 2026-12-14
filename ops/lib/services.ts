import "server-only";
import type { OpsRange } from "./ops-types";

/**
 * Server-side access to the services' ops endpoints. URLs and tokens never reach the
 * browser: the dashboard's own route handlers call these and pass the JSON through.
 */

interface ServiceConfig {
  name: string;
  url: string;
  token: string;
}

function service(name: string, urlVar: string, tokenVar: string): ServiceConfig {
  const url = process.env[urlVar];
  const token = process.env[tokenVar];
  if (!url || !token) throw new OpsConfigError(`${name}: set ${urlVar} and ${tokenVar} in ops/.env.local`);
  return { name, url: url.replace(/\/$/, ""), token };
}

export class OpsConfigError extends Error {}

export class ServiceUnavailableError extends Error {
  constructor(
    readonly service: string,
    message: string,
  ) {
    super(message);
  }
}

async function getJson(config: ServiceConfig, path: string): Promise<unknown> {
  let response: Response;
  try {
    response = await fetch(`${config.url}${path}`, {
      headers: { authorization: `Bearer ${config.token}` },
      cache: "no-store",
      signal: AbortSignal.timeout(10_000),
    });
  } catch (error) {
    throw new ServiceUnavailableError(config.name, `${config.name} is unreachable at ${config.url} (${(error as Error).message})`);
  }
  if (!response.ok) throw new ServiceUnavailableError(config.name, `${config.name} answered ${response.status}`);
  return response.json();
}

/** Backend: recognition ops snapshot (envelope `{ ok, data }`). */
export async function fetchRecognitionOps(range: OpsRange): Promise<unknown> {
  const body = (await getJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), `/internal/v1/ops/recognitions?range=${range}`)) as {
    data: unknown;
  };
  return body.data;
}

/** Backend: the DM assistant's stats and latest turns (envelope `{ ok, data }`). */
export async function fetchAssistantOps(range: OpsRange): Promise<unknown> {
  const body = (await getJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), `/internal/v1/ops/assistant?range=${range}`)) as { data: unknown };
  return body.data;
}

/** Backend: one assistant turn in full; null when the backend has no such turn. */
export async function fetchAssistantTurn(id: string): Promise<unknown | null> {
  const config = service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN");
  let response: Response;
  try {
    response = await fetch(`${config.url}/internal/v1/ops/assistant/turns/${encodeURIComponent(id)}`, {
      headers: { authorization: `Bearer ${config.token}` },
      cache: "no-store",
      signal: AbortSignal.timeout(10_000),
    });
  } catch (error) {
    throw new ServiceUnavailableError(config.name, `${config.name} is unreachable at ${config.url} (${(error as Error).message})`);
  }
  if (response.status === 404) return null;
  if (!response.ok) throw new ServiceUnavailableError(config.name, `${config.name} answered ${response.status}`);
  return ((await response.json()) as { data: unknown }).data;
}

/** Backend: the assistant's settings as the owner set them. */
export async function fetchAssistantSettings(): Promise<unknown> {
  const body = (await getJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), "/internal/v1/ops/assistant/settings")) as { data: unknown };
  return body.data;
}

/** Backend: change the assistant's settings; the backend's own refusal (a bad value) is passed through. */
export async function updateAssistantSettings(patch: unknown): Promise<unknown> {
  return sendJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), "PUT", "/internal/v1/ops/assistant/settings", patch);
}

/** A write with the service token: the backend's envelope unwrapped, its refusals kept with their status. */
async function sendJson(config: ServiceConfig, method: string, path: string, body: unknown): Promise<unknown> {
  let response: Response;
  try {
    response = await fetch(`${config.url}${path}`, {
      method,
      headers: { authorization: `Bearer ${config.token}`, "content-type": "application/json" },
      body: JSON.stringify(body),
      cache: "no-store",
      signal: AbortSignal.timeout(10_000),
    });
  } catch (error) {
    throw new ServiceUnavailableError(config.name, `${config.name} is unreachable at ${config.url} (${(error as Error).message})`);
  }
  const envelope = (await response.json().catch(() => null)) as { ok?: boolean; data?: unknown; error?: { message?: string; details?: unknown } } | null;
  if (!response.ok || !envelope?.ok) {
    const details = envelope?.error?.details;
    const fields = details && typeof details === "object" ? Object.entries(details as Record<string, unknown>).map(([k, v]) => `${k}: ${Array.isArray(v) ? v.join(", ") : String(v)}`) : [];
    throw new BackendRequestError(response.status, [envelope?.error?.message ?? `${config.name} answered ${response.status}`, ...fields].join(" · "));
  }
  return envelope.data;
}

/** Menus: menu discovery summaries for a set of places, keyed by google_place_id. */
export async function fetchMenusForPlaces(googlePlaceIds: string[]): Promise<Record<string, unknown[]>> {
  if (googlePlaceIds.length === 0) return {};
  const urlVar = "MENUS_API_URL";
  const tokenVar = "MENUS_OPS_TOKEN";
  const url = process.env[urlVar];
  const token = process.env[tokenVar];
  if (!url || !token) return {};
  const config: ServiceConfig = { name: "Menus", url: url.replace(/\/$/, ""), token };
  const param = encodeURIComponent(googlePlaceIds.join(","));
  const body = (await getJson(config, `/internal/v1/ops/menus?google_place_ids=${param}`)) as { data: Record<string, unknown[]> };
  return body.data ?? {};
}

/** Menus: one menu's full detail — categories and items. */
export async function fetchMenuDetail(menuId: string): Promise<unknown | null> {
  const urlVar = "MENUS_API_URL";
  const tokenVar = "MENUS_OPS_TOKEN";
  const url = process.env[urlVar];
  const token = process.env[tokenVar];
  if (!url || !token) return null;
  const config: ServiceConfig = { name: "Menus", url: url.replace(/\/$/, ""), token };
  let response: Response;
  try {
    response = await fetch(`${config.url}/internal/v1/ops/menus/${encodeURIComponent(menuId)}`, {
      headers: { authorization: `Bearer ${config.token}` },
      cache: "no-store",
      signal: AbortSignal.timeout(10_000),
    });
  } catch {
    return null;
  }
  if (response.status === 404) return null;
  if (!response.ok) return null;
  return ((await response.json()) as { data: unknown }).data;
}

/** Menus: list all menus with place names and counts. */
export async function fetchMenuList(): Promise<unknown[]> {
  const urlVar = "MENUS_API_URL";
  const tokenVar = "MENUS_OPS_TOKEN";
  const url = process.env[urlVar];
  const token = process.env[tokenVar];
  if (!url || !token) return [];
  const config: ServiceConfig = { name: "Menus", url: url.replace(/\/$/, ""), token };
  const body = (await getJson(config, "/internal/v1/ops/menu-list")) as { data: unknown[] };
  return body.data ?? [];
}

/** Instagram channel: DM ops snapshot. */
export async function fetchInstagramOps(range: OpsRange): Promise<unknown> {
  return getJson(service("Instagram", "INSTAGRAM_API_URL", "INSTAGRAM_OPS_TOKEN"), `/ops/stats?range=${range}`);
}

/* ── Recognition tester: the public API, as the backend's test user ──────────────────── */

/** The backend refused the request itself (a bad link, an unknown id); the status and message are its own. */
export class BackendRequestError extends Error {
  constructor(
    readonly status: number,
    message: string,
  ) {
    super(message);
  }
}

/** A Supabase token lives an hour; this is renewed a little before. */
const TEST_USER_TOKEN_TTL_MS = 50 * 60_000;
let testUserToken: { token: string; expiresAt: number } | null = null;

/**
 * A token for the backend's test user (`GET /internal/v1/ops/test-user-token`, behind the
 * dashboard's service token). The tester acts as that user, exactly as the old test page did,
 * so a run from here is indistinguishable from one the app sends.
 */
async function testUserBearer(): Promise<string> {
  if (testUserToken && testUserToken.expiresAt > Date.now()) return testUserToken.token;
  const { name, url, token } = service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN");
  let response: Response;
  try {
    response = await fetch(`${url}/internal/v1/ops/test-user-token`, {
      headers: { authorization: `Bearer ${token}` },
      cache: "no-store",
      signal: AbortSignal.timeout(10_000),
    });
  } catch (error) {
    throw new ServiceUnavailableError(name, `${name} is unreachable at ${url} (${(error as Error).message})`);
  }
  const body = (await response.json().catch(() => null)) as { ok?: boolean; data?: { access_token?: string }; error?: { message?: string } } | null;
  if (!response.ok || !body?.ok || !body.data?.access_token) {
    throw new ServiceUnavailableError(
      name,
      body?.error?.message ?? `${name} gave no test-user token (${response.status}); set DEV_TEST_EMAIL and DEV_TEST_PASSWORD in its env`,
    );
  }
  testUserToken = { token: body.data.access_token, expiresAt: Date.now() + TEST_USER_TOKEN_TTL_MS };
  return testUserToken.token;
}

async function asTestUser(path: string, init: { method?: string; body?: string; bypassCache?: boolean } = {}): Promise<unknown> {
  const { name, url } = service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN");
  const token = await testUserBearer();
  let response: Response;
  try {
    response = await fetch(`${url}${path}`, {
      method: init.method ?? "GET",
      headers: {
        authorization: `Bearer ${token}`,
        "content-type": "application/json",
        ...(init.bypassCache ? { "x-bypass-cache": "true" } : {}),
      },
      body: init.body,
      cache: "no-store",
      signal: AbortSignal.timeout(15_000),
    });
  } catch (error) {
    throw new ServiceUnavailableError(name, `${name} is unreachable at ${url} (${(error as Error).message})`);
  }
  // A refused token is forgotten, so the next call signs in again.
  if (response.status === 401) testUserToken = null;
  const body = (await response.json().catch(() => null)) as { ok?: boolean; data?: unknown; error?: { message?: string } } | null;
  if (!response.ok || !body?.ok) throw new BackendRequestError(response.status, body?.error?.message ?? `${name} answered ${response.status}`);
  return body.data;
}

/** Enqueue a recognition for a link, as the app does; `bypassCache` makes the worker read the source again. */
export async function startRecognition(sourceUrl: string, bypassCache: boolean): Promise<unknown> {
  return asTestUser("/api/v1/recognitions", { method: "POST", body: JSON.stringify({ source_url: sourceUrl }), bypassCache });
}

/** The task's status and, once it has a result, its places. */
export async function fetchRecognitionStatus(id: string): Promise<unknown> {
  return asTestUser(`/api/v1/recognitions/${encodeURIComponent(id)}`);
}

/** Backend: one recognition in full; null when the backend has no such task. */
export async function fetchRecognitionDetail(id: string): Promise<unknown | null> {
  const config = service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN");
  let response: Response;
  try {
    response = await fetch(`${config.url}/internal/v1/ops/recognitions/${encodeURIComponent(id)}`, {
      headers: { authorization: `Bearer ${config.token}` },
      cache: "no-store",
      signal: AbortSignal.timeout(10_000),
    });
  } catch (error) {
    throw new ServiceUnavailableError(config.name, `${config.name} is unreachable at ${config.url} (${(error as Error).message})`);
  }
  if (response.status === 404) return null;
  if (!response.ok) throw new ServiceUnavailableError(config.name, `${config.name} answered ${response.status}`);
  return ((await response.json()) as { data: unknown }).data;
}

/* ── Plans and credits: /internal/v1/ops/billing ──────────────────────────────────── */

/** Backend: billing numbers for the range and the latest credit movements. */
export async function fetchBillingOps(range: OpsRange): Promise<unknown> {
  const body = (await getJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), `/internal/v1/ops/billing?range=${range}`)) as { data: unknown };
  return body.data;
}

/** Backend: the plans and credits settings as the owner set them. */
export async function fetchBillingSettings(): Promise<unknown> {
  const body = (await getJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), "/internal/v1/ops/billing/settings")) as { data: unknown };
  return body.data;
}

/** Backend: change the settings; its refusal (a bad value, Premium under Free) is passed through. */
export async function updateBillingSettings(patch: unknown): Promise<unknown> {
  return sendJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), "PUT", "/internal/v1/ops/billing/settings", patch);
}

/** Backend: people by Instagram username (any part) or exact user id, with their plan and credits. */
export async function findBillingPeople(query: string): Promise<unknown> {
  const body = (await getJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), `/internal/v1/ops/billing/people?q=${encodeURIComponent(query)}`)) as {
    data: unknown;
  };
  return body.data;
}

/** Backend: add or remove a person's credits; answers with their status after it. */
export async function changeCredits(userId: string, change: unknown): Promise<unknown> {
  return sendJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), "POST", `/internal/v1/ops/billing/people/${encodeURIComponent(userId)}/credits`, change);
}

/** Backend: set a person's plan; answers with their status after it. */
export async function setPlan(userId: string, plan: unknown): Promise<unknown> {
  return sendJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), "PUT", `/internal/v1/ops/billing/people/${encodeURIComponent(userId)}/plan`, plan);
}

/**
 * Backend: Google place data — calls per month and SKU against the monthly limits, and places missing
 * or moved. Months, not the page's range.
 */
export async function fetchPlaceOps(): Promise<unknown> {
  const body = (await getJson(service("Backend", "STASHH_API_URL", "STASHH_OPS_TOKEN"), "/internal/v1/ops/places")) as { data: unknown };
  return body.data;
}
