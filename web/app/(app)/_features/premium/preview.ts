import * as React from "react";

/**
 * Development only: `/app?sheet=premium&as=free` shows the paywall as a free
 * account sees it while signed in on Premium. Read from the address once, as
 * the app loads, because the app drops the query as soon as the sheet is up.
 */
function readAsFree(): boolean {
  if (process.env.NODE_ENV !== "development" || typeof window === "undefined") return false;
  return new URLSearchParams(window.location.search).get("as") === "free";
}

/** Captured at module load: before the app's first render replaces the address. */
const asFree = readAsFree();

const noSubscription = () => () => {};

/** Whether to preview the paywall as free; the server renders the real plan, so hydration matches. */
export function usePreviewAsFree(): boolean {
  return React.useSyncExternalStore(
    noSubscription,
    () => asFree,
    () => false,
  );
}

/** The app opened on the Premium sheet, as a free account sees it when `asFree` (development only). */
export function premiumPreviewPath(asFree: boolean): string {
  return `/app?sheet=premium${asFree ? "&as=free" : ""}`;
}
