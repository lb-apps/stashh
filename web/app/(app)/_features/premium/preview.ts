import * as React from "react";

/**
 * Development only, on a Premium account: `/app?sheet=premium&as=free` shows the paywall as a free
 * account sees it, and `&as=welcome` the welcome right after a purchase. Read from the address
 * once, as the app loads, because the app drops the query as soon as the sheet is up.
 */
export type PremiumPreview = "free" | "welcome";

const isPreview = (value: unknown): value is PremiumPreview => value === "free" || value === "welcome";

function readPreview(): PremiumPreview | null {
  if (process.env.NODE_ENV !== "development" || typeof window === "undefined") return null;
  const as = new URLSearchParams(window.location.search).get("as");
  return isPreview(as) ? as : null;
}

/** Captured at module load: before the app's first render replaces the address. */
const preview = readPreview();

const noSubscription = () => () => {};

/** Which preview to show, if any; the server renders the real plan, so hydration matches. */
export function usePremiumPreview(): PremiumPreview | null {
  return React.useSyncExternalStore(
    noSubscription,
    () => preview,
    () => null,
  );
}

/** The app opened on the Premium sheet, showing `as` when it names a preview (development only). */
export function premiumPreviewPath(as: unknown): string {
  return `/app?sheet=premium${isPreview(as) ? `&as=${as}` : ""}`;
}
