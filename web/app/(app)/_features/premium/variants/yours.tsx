"use client";

import * as React from "react";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import { usePlaces } from "@/lib/stashh/queries";
import type { PremiumPeriod } from "@/lib/stashh/types";
import { SheetBody, SheetTitle } from "../../shell/sheet-parts";
import { premiumCopy } from "../copy";
import { CheckoutButton, FooterStack, PeriodPicker, Terms, type VariantProps } from "../offer-parts";
import { PlacesWheel } from "./hero";

/**
 * E — Yours. Sells with the person's own map: a fan of the places they have
 * already saved, how many, and what Premium makes of that each day. The
 * period is a segmented control and the price sits under it. Someone with no
 * places yet gets the benefit headline instead.
 */
export function YoursPaywall({ status, checkout }: VariantProps) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const places = usePlaces().data ?? [];
  const [period, setPeriod] = React.useState<PremiumPeriod>("yearly");
  const n = (count: number) => formatCount(count, locale);

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-10)">
        <PlacesWheel
          headline={
            <h2 className="ds-title-2" style={{ margin: 0, textWrap: "balance" }}>
              {places.length ? c.yours.headline(n(places.length)) : c.stack.headline}
            </h2>
          }
          sub={
            <p className="ds-body" style={{ margin: 0, color: TEXT_SECONDARY_STRONG, textWrap: "balance" }}>
              {c.yours.pitch(n(status.plan_limits.premium))}
            </p>
          }
        />
        <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-6)" }}>
          <PeriodPicker value={period} onChange={setPeriod} />
          <p className="ds-headline" style={{ margin: 0, textAlign: "center", fontVariantNumeric: "tabular-nums" }}>
            {checkout.prices ? c.price[period](checkout.prices.billed[period]) : " "}
            {period === "yearly" && checkout.prices ? (
              <span className="ds-caption" style={{ display: "block", color: TEXT_SECONDARY_STRONG }}>
                {c.save(checkout.prices.savePercent)} · {c.perMonth(checkout.prices.yearlyPerMonth)}
              </span>
            ) : null}
          </p>
        </div>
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

