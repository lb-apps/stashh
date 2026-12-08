import { notFound } from "next/navigation";
import { isDeviceName } from "./devices";
import { PAYWALL_VARIANTS, paywallPreviewPath } from "../../../_features/premium/variant";
import { InstagramBrowser } from "./instagram-browser";

/**
 * Development only: the app inside a mock of Instagram's iOS in-app browser.
 * `?device=iphone-16 | iphone-16-pro-max | iphone-se` picks the screen;
 * `?inset=<points>` overrides the home-bar inset the webview reports.
 * `?paywall=<variant>` opens the app on that Premium paywall, and `&as=free`
 * shows it as a free account sees it (`_features/premium/variant.ts`).
 */
export default async function InstagramBrowserPage({ searchParams }: PageProps<"/app/dev/iab">) {
  if (process.env.NODE_ENV === "production") notFound();
  const { device, inset, paywall, as } = await searchParams;
  const bottomInset = typeof inset === "string" && /^\d+$/.test(inset) ? Number(inset) : undefined;
  const variant = PAYWALL_VARIANTS.find((v) => v === paywall);
  return (
    <InstagramBrowser
      device={isDeviceName(device) ? device : "iphone-16"}
      bottomInset={bottomInset}
      src={variant ? paywallPreviewPath(variant, as === "free") : "/app"}
    />
  );
}
