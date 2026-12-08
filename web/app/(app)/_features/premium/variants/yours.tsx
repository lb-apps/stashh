"use client";

import * as React from "react";
import { PlacePhoto } from "@/lib/discovery/components/PlacePhoto";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import { usePlaces } from "@/lib/stashh/queries";
import type { PremiumPeriod, SavedPlace } from "@/lib/stashh/types";
import { CATEGORY_GLYPH } from "../../places/category-glyph";
import { SheetBody, SheetTitle } from "../../shell/sheet-parts";
import { premiumCopy } from "../copy";
import { CheckoutButton, FooterStack, PeriodPicker, Terms, type VariantProps } from "../offer-parts";

/** The fan of photos: how many, their size (px), how far each overlaps the last, and their tilt (deg). */
const FAN = { count: 5, size: 84, overlap: 30, tilt: [-9, -4, 1, 5, 10] } as const;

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
  const shown = places.filter((place) => place.thumbnail_url).slice(0, FAN.count);

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-10)">
        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: "var(--sp-8)", textAlign: "center" }}>
          {shown.length ? <Fan places={shown} /> : null}
          <div>
            <h2 className="ds-title-2" style={{ margin: 0, textWrap: "balance" }}>
              {places.length ? c.yours.headline(n(places.length)) : c.stack.headline}
            </h2>
            <p className="ds-body-lg" style={{ margin: "var(--sp-4) 0 0", color: TEXT_SECONDARY_STRONG, textWrap: "balance" }}>
              {c.yours.pitch(n(status.plan_limits.premium))}
            </p>
          </div>
        </div>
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

/** Their places' photos, overlapping and tilted like prints on a table. Decoration: the heading says how many. */
function Fan({ places }: { places: SavedPlace[] }) {
  return (
    <div aria-hidden="true" style={{ display: "flex", justifyContent: "center", paddingTop: "var(--sp-4)" }}>
      {places.map((place, i) => (
        <PlacePhoto
          key={place.id}
          src={place.thumbnail_url}
          category={place.category_group}
          glyph={CATEGORY_GLYPH[place.category_group]}
          width={FAN.size}
          height={FAN.size}
          radius="var(--r-card)"
          raised
          style={{
            marginInlineStart: i === 0 ? 0 : -FAN.overlap,
            transform: `rotate(${FAN.tilt[i] ?? 0}deg) translateY(${Math.abs(i - (places.length - 1) / 2) * 6}px)`,
            zIndex: places.length - Math.abs(i - Math.floor(places.length / 2)),
            overflow: "hidden",
          }}
        />
      ))}
    </div>
  );
}
