"use client";

import * as React from "react";
import { Coins, SearchCheck, Zap } from "lucide-react";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import type { PremiumPeriod } from "@/lib/stashh/types";
import { SheetBody, SheetTitle } from "../../shell/sheet-parts";
import { premiumCopy } from "../copy";
import { Benefit, CheckoutButton, FooterStack, PlanOptions, Terms, type VariantProps } from "../offer-parts";

/**
 * A — Plans. The benchmark paywall: the benefit as the headline, three
 * benefits, then yearly and monthly as two cards with yearly chosen and its
 * saving on it, and one button.
 */
export function StackPaywall({ status, checkout }: VariantProps) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const [period, setPeriod] = React.useState<PremiumPeriod>("yearly");
  const n = (count: number) => formatCount(count, locale);

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-10)">
        <h2 className="ds-title-2" style={{ margin: 0, textWrap: "balance" }}>
          {c.stack.headline}
        </h2>
        <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-7)" }}>
          <Benefit icon={Zap}>{c.stack.more(n(status.plan_limits.free), n(status.plan_limits.premium))}</Benefit>
          <Benefit icon={SearchCheck}>{c.stack.fair}</Benefit>
          <Benefit icon={Coins}>{c.stack.keep}</Benefit>
        </div>
        <PlanOptions value={period} onChange={setPeriod} prices={checkout.prices} />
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
