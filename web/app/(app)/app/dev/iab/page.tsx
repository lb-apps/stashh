import { notFound } from "next/navigation";
import { isDeviceName } from "./devices";
import { premiumPreviewPath } from "../../../_features/premium/preview";
import { InstagramBrowser } from "./instagram-browser";

/**
 * Development only: the app inside a mock of Instagram's iOS in-app browser.
 * `?device=iphone-16 | iphone-16-pro-max | iphone-se` picks the screen;
 * `?inset=<points>` overrides the home-bar inset the webview reports.
 * `?sheet=premium` opens the app on the Premium sheet; `&as=free` shows the
 * paywall as a free account sees it and `&as=welcome` the welcome after a
 * purchase (`_features/premium/preview.ts`).
 */
export default async function InstagramBrowserPage({ searchParams }: PageProps<"/app/dev/iab">) {
  if (process.env.NODE_ENV === "production") notFound();
  const { device, inset, sheet, as } = await searchParams;
  const bottomInset = typeof inset === "string" && /^\d+$/.test(inset) ? Number(inset) : undefined;
  return (
    <InstagramBrowser
      device={isDeviceName(device) ? device : "iphone-16"}
      bottomInset={bottomInset}
      src={sheet === "premium" ? premiumPreviewPath(as) : "/app"}
    />
  );
}
