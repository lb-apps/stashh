import * as React from "react";

/**
 * The paywall's five designs, built side by side so the owner can pick one
 * (docs/paywall-research-2026.md). Production shows `SHIPPED_VARIANT`. In
 * development a link chooses: `/app?sheet=premium&paywall=<variant>`, plus
 * `&as=free` to see the offer while signed in on Premium. The choice is read
 * from the address once, as the app loads, because the app drops the query
 * as soon as the sheet is up.
 */
export const PAYWALL_VARIANTS = ["stack", "limit", "brand", "daily", "yours"] as const;
export type PaywallVariant = (typeof PAYWALL_VARIANTS)[number];

/** The app opened on one variant of the paywall (development only). */
export function paywallPreviewPath(variant: PaywallVariant, asFree: boolean): string {
  return `/app?sheet=premium&paywall=${variant}${asFree ? "&as=free" : ""}`;
}

/** What production shows until the owner picks one. */
export const SHIPPED_VARIANT: PaywallVariant = "stack";

interface PaywallPreview {
  variant: PaywallVariant;
  /** Show the offer as a free account sees it, whatever the plan (development only). */
  asFree: boolean;
}

const SHIPPED: PaywallPreview = { variant: SHIPPED_VARIANT, asFree: false };

function readAddress(): PaywallPreview {
  if (process.env.NODE_ENV !== "development" || typeof window === "undefined") return SHIPPED;
  const query = new URLSearchParams(window.location.search);
  const variant = PAYWALL_VARIANTS.find((v) => v === query.get("paywall")) ?? SHIPPED_VARIANT;
  return { variant, asFree: query.get("as") === "free" };
}

/** Captured at module load: before the app's first render replaces the address. */
const preview = readAddress();

const noSubscription = () => () => {};

/** The variant to show and whether to preview it as free; the server renders the shipped one, so hydration matches. */
export function usePaywallPreview(): PaywallPreview {
  return React.useSyncExternalStore(
    noSubscription,
    () => preview,
    () => SHIPPED,
  );
}
