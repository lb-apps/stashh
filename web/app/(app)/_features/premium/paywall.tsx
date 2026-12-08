"use client";

import * as React from "react";
import { track } from "@/lib/analytics/analytics";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import type { BillingStatus, PremiumPeriod } from "@/lib/stashh/types";
import { SheetBody, SheetTitle } from "../shell/sheet-parts";
import { usePremiumCheckout } from "./checkout";
import { premiumCopy } from "./copy";
import { Checklist, CheckoutButton, FooterStack, PlanOptions, Terms } from "./offer-parts";
import { PlacesWheel } from "./places-wheel";

/**
 * The paywall, for someone on free: the headline inside a slowly turning arc
 * of the places the person saved last, what Premium gives as a three-line
 * checklist, then yearly and monthly as two matching cards with yearly chosen
 * and its saving on its top edge, and one button. One screen, no scroll.
 */
export function Paywall({ status }: { status: BillingStatus }) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const checkout = usePremiumCheckout(status);
  const [period, setPeriod] = React.useState<PremiumPeriod>("yearly");
  const n = (count: number) => formatCount(count, locale);

  const choose = (next: PremiumPeriod) => {
    setPeriod(next);
    track("premium_period_changed", { period: next });
  };

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-7)" end="var(--sp-10)">
        <PlacesWheel>
          <h2 className="ds-title-1" style={{ margin: 0, fontWeight: "var(--fw-bold)", textWrap: "balance" }}>
            {c.offer.headline}
          </h2>
        </PlacesWheel>
        <Checklist items={[c.offer.more(n(status.plan_limits.free), n(status.plan_limits.premium)), c.offer.fair, c.offer.cancel]} />
        <PlanOptions value={period} onChange={choose} prices={checkout.prices} />
      </SheetBody>
      <ScreenFooter>
        <FooterStack>
          <CheckoutButton checkout={checkout} period={period} />
          <Terms prices={checkout.prices} period={period} />
        </FooterStack>
      </ScreenFooter>
    </>
  );
}
