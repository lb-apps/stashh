import { notFound } from "next/navigation";
import { PAYWALL_VARIANTS, paywallPreviewPath } from "../../../_features/premium/variant";
import { isDeviceName } from "../iab/devices";
import { InstagramBrowser } from "../iab/instagram-browser";

/** Each phone's scale on the board: five iPhone 16s side by side on a laptop screen. */
const BOARD_SCALE = 0.62;

/**
 * Development only: the five Premium paywall variants side by side, each in
 * its own Instagram in-app browser, as a free account sees them (`?as=premium`
 * shows the signed-in account's own plan). Pick one in `variant.ts`.
 */
export default async function PaywallBoardPage({ searchParams }: PageProps<"/app/dev/paywalls">) {
  if (process.env.NODE_ENV === "production") notFound();
  const { device, as } = await searchParams;
  return (
    <main style={{ minHeight: "100dvh", display: "flex", gap: "var(--sp-8)", padding: "var(--sp-9)", overflowX: "auto", background: "var(--bone-300)" }}>
      {PAYWALL_VARIANTS.map((variant, i) => (
        <section key={variant} aria-label={variant} style={{ flex: "0 0 auto", display: "flex", flexDirection: "column", gap: "var(--sp-5)" }}>
          <h2 className="ds-micro" style={{ margin: 0, textTransform: "uppercase", letterSpacing: "var(--tr-micro)" }}>
            {String.fromCharCode(65 + i)} · {variant}
          </h2>
          <InstagramBrowser
            device={isDeviceName(device) ? device : "iphone-16"}
            src={paywallPreviewPath(variant, as !== "premium")}
            scale={BOARD_SCALE}
          />
        </section>
      ))}
    </main>
  );
}
