"use client";

import * as React from "react";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import type { PremiumPeriod } from "@/lib/stashh/types";
import { SheetBody, SheetTitle } from "../../shell/sheet-parts";
import { premiumCopy } from "../copy";
import { Checklist, CheckoutButton, FooterStack, PlanOptions, Terms, type VariantProps } from "../offer-parts";
import { PlacesWheel } from "./hero";

/**
 * A — Plans. The benchmark paywall: the headline inside a slowly turning arc
 * of the places the person saved last, what Premium gives as a three-line
 * checklist, then yearly and monthly as two matching cards side by side with
 * yearly chosen and its saving on its top edge, and one button.
 */
export function StackPaywall({ status, checkout }: VariantProps) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const [period, setPeriod] = React.useState<PremiumPeriod>("yearly");
  const n = (count: number) => formatCount(count, locale);

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-7)" end="var(--sp-10)">
        <PlacesWheel
          headline={
            <h2 className="ds-title-1" style={{ margin: 0, fontWeight: "var(--fw-bold)", textWrap: "balance" }}>
              {c.stack.headline}
            </h2>
          }
        />
        <Checklist items={[c.stack.more(n(status.plan_limits.free), n(status.plan_limits.premium)), c.stack.fair, c.stack.cancel]} />
        <PlanOptions value={period} onChange={setPeriod} prices={checkout.prices} layout="tiles" />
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
