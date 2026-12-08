"use client";

import * as React from "react";
import { SearchCheck, Zap } from "lucide-react";
import { Badge } from "@/lib/discovery/components/Badge";
import { Button } from "@/lib/discovery/components/Button";
import { MicroLabel } from "@/lib/discovery/components/MicroLabel";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import type { PremiumPeriod } from "@/lib/stashh/types";
import { SheetBody, SheetTitle } from "../../shell/sheet-parts";
import { premiumCopy } from "../copy";
import { Benefit, CheckoutButton, FooterStack, numeral, Terms, type VariantProps } from "../offer-parts";

/**
 * D — Daily. One plan on screen, yearly: its billed price at display size (the
 * largest price, as App Store 3.1.2 asks), the saving, and the same price as a
 * day's worth underneath. Monthly is one tap away, never hidden. Two benefits
 * under it.
 */
export function DailyPaywall({ status, checkout }: VariantProps) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const [period, setPeriod] = React.useState<PremiumPeriod>("yearly");
  const { prices } = checkout;
  const yearly = period === "yearly";
  const n = (count: number) => formatCount(count, locale);

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-10)">
        <h2 className="ds-title-2" style={{ margin: 0, textWrap: "balance" }}>
          {c.daily.headline}
        </h2>
        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: "var(--sp-4)" }}>
          <section
            aria-live="polite"
            style={{ alignSelf: "stretch", padding: "var(--sp-9) var(--sp-8)", borderRadius: "var(--r-card-lg)", background: "var(--surface-card)", boxShadow: "var(--sh-card-lg)", textAlign: "center" }}
          >
            <div style={{ display: "flex", alignItems: "center", justifyContent: "center", gap: "var(--sp-4)" }}>
              <MicroLabel as="h3" tone="cobalt" style={{ margin: 0 }}>
                {c.periods[period]}
              </MicroLabel>
              {yearly && prices ? <Badge tone="cobalt">{c.save(prices.savePercent)}</Badge> : null}
            </div>
            <p style={{ ...numeral("display-1"), marginTop: "var(--sp-5)", color: "var(--text-primary)" }}>{prices ? prices.billed[period] : " "}</p>
            <p className="ds-body" style={{ margin: "var(--sp-3) 0 0", color: TEXT_SECONDARY_STRONG, fontVariantNumeric: "tabular-nums" }}>
              {prices ? (yearly ? c.daily.perDay(prices.yearlyPerDay) : c.price.monthly(prices.billed.monthly)) : " "}
            </p>
          </section>
          <Button variant="ghost" size="md" shape="pill" onClick={() => setPeriod(yearly ? "monthly" : "yearly")}>
            {yearly ? c.daily.toMonthly : c.daily.toYearly}
          </Button>
        </div>
        <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-7)" }}>
          <Benefit icon={Zap}>{c.stack.more(n(status.plan_limits.free), n(status.plan_limits.premium))}</Benefit>
          <Benefit icon={SearchCheck}>{c.stack.fair}</Benefit>
        </div>
      </SheetBody>
      <ScreenFooter>
        <FooterStack>
          <CheckoutButton checkout={checkout} period={period} />
          <Terms prices={prices} period={period} />
        </FooterStack>
      </ScreenFooter>
    </>
  );
}
