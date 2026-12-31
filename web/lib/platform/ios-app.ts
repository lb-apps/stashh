/**
 * The way from a DM link into the Stashh iOS app. Instagram's in-app browser never follows a
 * universal link, but it does hand a custom URL scheme to the app that owns it.
 *
 * A page cannot ask whether an app is installed, and trying the scheme on a phone without it would
 * interrupt the person for nothing. So it is tried only where the app is known to be: the link says
 * so (`?in=app`, the DM's answer to "uygulama"), or it has opened from this browser before.
 */
const SCHEME = process.env.NODE_ENV === "production" ? "io.littlebigapps.stashh" : "io.littlebigapps.stashh.staging";

/** Set once the app has opened from this browser; the next link goes straight to it. */
export const IOS_APP_COOKIE = "stashh_ios_app";

const YEAR_SECONDS = 365 * 24 * 60 * 60;

export function rememberIosApp(isHere: boolean): void {
  document.cookie = `${IOS_APP_COOKIE}=1; path=/app; max-age=${isHere ? YEAR_SECONDS : 0}; samesite=lax; secure`;
}

/**
 * Signs the person in inside the app. Any app can claim a scheme, so it carries a token that works
 * once and expires within the hour, never the link's own code, which works for good.
 */
export function iosAppSignInUrl(tokenHash: string, next: string | null): string {
  const query = new URLSearchParams({ token_hash: tokenHash });
  if (next) query.set("next", next);
  return `${SCHEME}://sign-in?${query}`;
}
