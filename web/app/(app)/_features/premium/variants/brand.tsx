"use client";

import * as React from "react";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { NUMERAL_HERO } from "@/lib/discovery/pending-tokens";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import type { PremiumPeriod } from "@/lib/stashh/types";
import { SheetBody, SheetTitle } from "../../shell/sheet-parts";
import { premiumCopy } from "../copy";
import { CheckoutButton, FooterStack, numeral, ON_BRAND_SECONDARY, PlanOptions, Terms, type VariantProps } from "../offer-parts";

/**
 * C — Brand. The sheet commits to brand mode (the page sheet is presented
 * cobalt for it): Premium's daily number at hero size, two lines, and the
 * plans as cards on the cobalt with the chosen one white. The button is the
 * white on-brand pill. No glossy object until its render exists: the number
 * is the hero, and a placeholder orb cost the plans their room.
 */
export function BrandPaywall({ status, checkout }: VariantProps) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const [period, setPeriod] = React.useState<PremiumPeriod>("yearly");

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-9)">
        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", textAlign: "center" }}>
          <p style={{ ...numeral("display-1"), ...NUMERAL_HERO, color: "var(--white)" }}>{formatCount(status.plan_limits.premium, locale)}</p>
          <h2
            style={{
              margin: "var(--sp-4) 0 0",
              fontFamily: "var(--font-display)",
              fontSize: "var(--fs-title-1)",
              lineHeight: "var(--lh-title-1)",
              fontWeight: "var(--fw-heavy)",
              letterSpacing: "var(--tr-title)",
              color: "var(--white)",
            }}
          >
            {c.brand.lines[0]}
            <br />
            {c.brand.lines[1]}
          </h2>
          <p className="ds-body-lg" style={{ margin: "var(--sp-5) 0 0", color: ON_BRAND_SECONDARY, textWrap: "balance" }}>
            {c.brand.sub}
          </p>
        </div>
        <PlanOptions value={period} onChange={setPeriod} prices={checkout.prices} tone="brand" />
      </SheetBody>
      <ScreenFooter>
        <FooterStack>
          <CheckoutButton checkout={checkout} period={period} tone="brand" />
          <Terms prices={checkout.prices} period={period} tone="brand" />
        </FooterStack>
      </ScreenFooter>
    </>
  );
}
