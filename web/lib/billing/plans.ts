import "server-only";
import type { Plan } from "@/lib/stashh/types";

/** How often the public pricing page re-reads the allowances (seconds). */
export const PLAN_LIMITS_REVALIDATE = 300;

/**
 * Each plan's daily allowance as the database enforces it now, read through the backend's
 * internal API with the service token (which never leaves the Next server). Null when the
 * backend cannot answer: the pricing page then renders without the numbers and tries again
 * at its next revalidation, so a backend outage never fails a web build.
 */
export async function getPlanLimits(): Promise<Record<Plan, number> | null> {
  const baseUrl = process.env.STASHH_API_URL;
  const token = process.env.STASHH_INTERNAL_TOKEN;
  if (!baseUrl || !token) return null;

  const response = await fetch(new URL("/internal/v1/billing/plans", baseUrl), {
    headers: { Authorization: `Bearer ${token}` },
    next: { revalidate: PLAN_LIMITS_REVALIDATE },
  }).catch(() => null);
  if (!response?.ok) return null;

  const body = (await response.json().catch(() => null)) as { data?: { plan_limits?: { free?: unknown; premium?: unknown } } } | null;
  const free = body?.data?.plan_limits?.free;
  const premium = body?.data?.plan_limits?.premium;
  return isCount(free) && isCount(premium) ? { free, premium } : null;
}

function isCount(value: unknown): value is number {
  return typeof value === "number" && Number.isInteger(value) && value >= 0;
}
