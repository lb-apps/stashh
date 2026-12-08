"use client";

import * as React from "react";
import { Clock } from "lucide-react";
import { Button } from "@/lib/discovery/components/Button";
import { Glyph } from "@/lib/discovery/components/Glyph";
import { MicroLabel } from "@/lib/discovery/components/MicroLabel";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount, formatUntil } from "@/lib/stashh/format";
import type { PremiumPeriod } from "@/lib/stashh/types";
import { SheetBody, SheetTitle } from "../../shell/sheet-parts";
import { useCloseScreen } from "../../shell/sheet-state";
import { premiumCopy } from "../copy";
import { CheckoutButton, FooterStack, numeral, PeriodPicker, Terms, type VariantProps } from "../offer-parts";

/** The allowance meter's bar height, px. */
const BAR_H = 10;

/**
 * B — Limit. Meets the person where the DM's quota reply leaves them: today's
 * free analyses spent, drawn as a full meter, and when the next one comes
 * back. Premium is one card with its number, the period and the price. Waiting
 * is offered as plainly as paying. Opened before the allowance is spent, it
 * leads with the benefit instead.
 */
export function LimitPaywall({ status, checkout }: VariantProps) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const close = useCloseScreen();
  const [period, setPeriod] = React.useState<PremiumPeriod>("yearly");
  const limit = status.daily_limit;
  const used = Math.min(status.used_today, limit);
  const spent = limit > 0 && used >= limit;
  const n = (count: number) => formatCount(count, locale);

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-10)">
        <section style={{ display: "flex", flexDirection: "column", gap: "var(--sp-6)" }}>
          <Meter used={used} limit={limit} />
          <h2 className="ds-title-2" style={{ margin: 0, textWrap: "balance" }}>
            {spent ? c.limit.title(n(limit)) : c.stack.headline}
          </h2>
          {spent && status.next_free_at ? (
            <p className="ds-body" style={{ display: "flex", alignItems: "center", gap: "var(--sp-4)", margin: 0, color: TEXT_SECONDARY_STRONG }}>
              <Glyph icon={Clock} />
              {c.limit.wait(formatUntil(status.next_free_at, locale))}
            </p>
          ) : null}
        </section>

        <section
          aria-label={c.plans.premium}
          style={{ display: "flex", flexDirection: "column", gap: "var(--sp-7)", padding: "var(--sp-8)", borderRadius: "var(--r-card-lg)", background: "var(--surface-card)", boxShadow: "var(--sh-card-lg)" }}
        >
          <div>
            <MicroLabel as="h3" tone="cobalt" style={{ margin: 0 }}>
              {c.plans.premium}
            </MicroLabel>
            <p style={{ ...numeral("display-1"), marginTop: "var(--sp-2)", color: "var(--text-primary)" }}>{n(status.plan_limits.premium)}</p>
            <p className="ds-caption" style={{ margin: 0, color: TEXT_SECONDARY_STRONG }}>
              {c.perDay}
            </p>
          </div>
          <PeriodPicker value={period} onChange={setPeriod} />
        </section>
      </SheetBody>
      <ScreenFooter>
        <FooterStack>
          <CheckoutButton checkout={checkout} period={period} />
          {spent ? (
            <Button variant="ghost" size="lg" shape="pill" fullWidth onClick={() => close()}>
              {c.limit.waitButton}
            </Button>
          ) : null}
          <Terms prices={checkout.prices} period={period} />
        </FooterStack>
      </ScreenFooter>
    </>
  );
}

/** Today's allowance as one bar per analysis: spent ones in ink, the rest sunken. The heading under it says it in words. */
function Meter({ used, limit }: { used: number; limit: number }) {
  return (
    <div
      aria-hidden="true"
      style={{ display: "grid", gridTemplateColumns: `repeat(${Math.max(1, limit)}, 1fr)`, gap: "var(--sp-3)" }}
    >
      {Array.from({ length: limit }, (_, i) => (
        <span key={i} style={{ height: BAR_H, borderRadius: "var(--r-pill)", background: i < used ? "var(--grey-800)" : "var(--surface-sunken)" }} />
      ))}
    </div>
  );
}
