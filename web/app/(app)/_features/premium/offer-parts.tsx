"use client";

import * as React from "react";
import { Check, Clock, type LucideIcon } from "lucide-react";
import { Badge } from "@/lib/discovery/components/Badge";
import { Button } from "@/lib/discovery/components/Button";
import { Glyph } from "@/lib/discovery/components/Glyph";
import { SegmentedControl } from "@/lib/discovery/components/SegmentedControl";
import { TEXT_DANGER_STRONG, TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { focusOutline } from "@/lib/discovery/use-pressable";
import { useCopy, useT } from "@/lib/i18n/provider";
import type { BillingStatus, PremiumPeriod } from "@/lib/stashh/types";
import type { Checkout, PremiumPrices } from "./checkout";
import { premiumCopy } from "./copy";

/** What every variant is drawn from: the person's plan and allowance, and the way in. */
export interface VariantProps {
  status: BillingStatus;
  checkout: Checkout;
}

/**
 * The parts the paywall variants are composed from, so a price, a plan, the
 * button and the terms read the same in every one. `tone="brand"` draws a part
 * on the full-bleed cobalt sheet.
 */

export type Tone = "utility" | "brand";

export const PERIODS: PremiumPeriod[] = ["monthly", "yearly"];
/** Yearly first: it is the one most people keep, and the one the cards pre-select. */
const PERIODS_YEARLY_FIRST: PremiumPeriod[] = ["yearly", "monthly"];
/** The large button's height (Discovery `Button` size `lg`), so "soon" takes its place without a jump. */
const CTA_H = 58;
/** The plan cards' radio mark, px. */
const MARK = 24;
/** The edge of a plan card and its radio mark when not chosen, drawn inside so it takes no room. */
const UNCHOSEN_EDGE = "inset 0 0 0 2px var(--grey-300)";
/** Secondary text on cobalt: white, softened, still over 4.5:1 on cobalt-500. */
export const ON_BRAND_SECONDARY = "color-mix(in srgb, var(--white) 82%, transparent)";

/** Rounded scoreboard numerals, at a display size. */
export function numeral(size: "display-1" | "display-2"): React.CSSProperties {
  return {
    margin: 0,
    fontFamily: "var(--font-rounded)",
    fontSize: `var(--fs-${size})`,
    lineHeight: `var(--lh-${size})`,
    fontWeight: "var(--fw-black)",
    letterSpacing: "var(--tr-display)",
    fontVariantNumeric: "tabular-nums",
  };
}

/** A benefit beside its glyph. */
export function Benefit({ icon, children }: { icon: LucideIcon; children: React.ReactNode }) {
  return (
    <p className="ds-body" style={{ display: "flex", gap: "var(--sp-6)", margin: 0 }}>
      <span style={{ flex: "0 0 auto", paddingTop: "var(--sp-1)", color: "var(--cobalt-500)" }}>
        <Glyph icon={icon} />
      </span>
      <span>{children}</span>
    </p>
  );
}

/**
 * What Premium gives, as a short checklist: a cobalt check beside each line.
 * The lines keep one left edge; the list as a whole sits centred under a
 * centred headline.
 */
export function Checklist({ items }: { items: React.ReactNode[] }) {
  return (
    <ul style={{ display: "flex", flexDirection: "column", gap: "var(--sp-3)", width: "fit-content", maxWidth: "100%", margin: "0 auto", padding: 0, listStyle: "none" }}>
      {items.map((item, i) => (
        <li key={i} className="ds-body" style={{ display: "flex", alignItems: "center", gap: "var(--sp-6)" }}>
          <span
            aria-hidden="true"
            style={{
              flex: "0 0 auto",
              display: "grid",
              placeItems: "center",
              width: MARK,
              height: MARK,
              borderRadius: "var(--r-circle)",
              background: "var(--fill-primary)",
              boxShadow: "var(--gloss-top)",
              color: "var(--white)",
            }}
          >
            <Glyph icon={Check} size={14} strokeWidth={3} />
          </span>
          {item}
        </li>
      ))}
    </ul>
  );
}

/**
 * Yearly and monthly as two cards to choose between — a radio group of native
 * inputs, so arrows and focus work as a form's do. The billed amount is the
 * card's largest price; the yearly card adds its monthly equivalent, smaller,
 * and the saving. On cobalt the chosen card turns white. `rows` stacks the
 * cards as full-width rows; `tiles` sets them side by side as upright cards
 * of the same three centred lines (period, price, then the yearly card's
 * monthly equivalent or "billed monthly"), with the saving on the yearly
 * card's top edge. Either way both cards are one size.
 */
export function PlanOptions({
  value,
  onChange,
  prices,
  tone = "utility",
  layout = "rows",
}: {
  value: PremiumPeriod;
  onChange: (period: PremiumPeriod) => void;
  prices: PremiumPrices | null;
  tone?: Tone;
  layout?: PlanLayout;
}) {
  const c = useCopy(premiumCopy);
  const name = React.useId();
  // Tiles leave room above for the saving that rides the yearly card's top edge, and a little more, so the cards stand apart from what is above.
  const grid: React.CSSProperties =
    layout === "tiles" ? { gridTemplateColumns: "repeat(2, minmax(0, 1fr))", paddingTop: "var(--sp-8)" } : { gridAutoRows: "1fr" };
  return (
    <div role="radiogroup" aria-label={c.period} style={{ display: "grid", ...grid, gap: "var(--sp-5)" }}>
      {PERIODS_YEARLY_FIRST.map((period) => (
        <PlanOption
          key={period}
          name={name}
          period={period}
          checked={value === period}
          onChange={onChange}
          prices={prices}
          tone={tone}
          layout={layout}
        />
      ))}
    </div>
  );
}

export type PlanLayout = "rows" | "tiles";

function PlanOption({
  name,
  period,
  checked,
  onChange,
  prices,
  tone,
  layout,
}: {
  name: string;
  period: PremiumPeriod;
  checked: boolean;
  onChange: (period: PremiumPeriod) => void;
  prices: PremiumPrices | null;
  tone: Tone;
  layout: PlanLayout;
}) {
  const c = useCopy(premiumCopy);
  const [focused, setFocused] = React.useState(false);
  const brand = tone === "brand";
  const yearly = period === "yearly";
  // On cobalt the chosen card is white, its text ink (named: a brand sheet re-points --text-primary to white);
  // the other is a lighter wash of the cobalt.
  const ink = brand ? (checked ? "var(--ink)" : "var(--white)") : "var(--text-primary)";
  const secondary = brand && !checked ? ON_BRAND_SECONDARY : TEXT_SECONDARY_STRONG;
  const background = brand
    ? checked
      ? "var(--white)"
      : "color-mix(in srgb, var(--white) 14%, transparent)"
    : "var(--surface-card)";
  // On bone both cards are white: the chosen one lifts on its shadow, the other is outlined (the owner's call:
  // an edge, not a grey fill, reads as "not chosen"). Inset, so choosing a card never moves its contents.
  const edge = brand ? "none" : checked ? "var(--sh-card-lg)" : UNCHOSEN_EDGE;
  const tiles = layout === "tiles";
  // A no-break space holds the price's line while the prices load, so the card does not jump.
  const billed = prices ? prices.billed[period] : "\u00a0";

  const mark = (
    <span
      aria-hidden="true"
      style={{
        flex: "0 0 auto",
        display: "grid",
        placeItems: "center",
        width: MARK,
        height: MARK,
        borderRadius: "var(--r-circle)",
        background: checked ? "var(--fill-primary)" : brand ? "color-mix(in srgb, var(--white) 22%, transparent)" : "transparent",
        boxShadow: checked ? "var(--gloss-top)" : brand ? "inset 0 1px 2px rgba(28,25,20,0.12)" : UNCHOSEN_EDGE,
        color: "var(--white)",
      }}
    >
      {checked ? <Glyph icon={Check} size={14} strokeWidth={3} /> : null}
    </span>
  );
  const badge = yearly && prices ? <Badge tone={brand && !checked ? "onBrand" : "cobalt"}>{c.save(prices.savePercent)}</Badge> : null;
  const perMonth = yearly ? (
    <span className="ds-caption" style={{ display: "block", color: secondary, fontVariantNumeric: "tabular-nums" }}>
      {prices ? c.perMonth(prices.yearlyPerMonth) : " "}
    </span>
  ) : null;

  return (
    <label
      style={{
        position: "relative",
        display: "flex",
        flexDirection: tiles ? "column" : "row",
        alignItems: "center",
        textAlign: tiles ? "center" : undefined,
        gap: tiles ? "var(--sp-5)" : "var(--sp-6)",
        minHeight: "var(--hit-min)",
        padding: tiles ? "var(--sp-9) var(--sp-7) var(--sp-7)" : "var(--sp-6) var(--sp-8)",
        borderRadius: "var(--r-card-lg)",
        background,
        boxShadow: edge,
        color: ink,
        cursor: "pointer",
        transition: "background var(--dur-fast) var(--ease-out), box-shadow var(--dur-fast) var(--ease-out)",
        ...focusOutline(focused),
      }}
    >
      <input
        type="radio"
        name={name}
        value={period}
        checked={checked}
        onChange={() => onChange(period)}
        onFocus={(event) => setFocused(event.currentTarget.matches(":focus-visible"))}
        onBlur={() => setFocused(false)}
        style={{ position: "absolute", opacity: 0, width: 1, height: 1, margin: 0, pointerEvents: "none" }}
      />
      {tiles ? (
        <>
          {/* The saving rides the top edge and the mark sits in the corner, so both cards stack the same three centred lines. */}
          {badge ? <span style={{ position: "absolute", top: 0, left: "50%", transform: "translate(-50%, -50%)" }}>{badge}</span> : null}
          <span style={{ position: "absolute", top: "var(--sp-6)", right: "var(--sp-6)" }}>{mark}</span>
          <span className="ds-label" style={{ color: "inherit" }}>
            {c.periods[period]}
          </span>
          {/* The price and its sub-line read as one group, set apart from the period above. */}
          <span style={{ display: "flex", flexDirection: "column", alignItems: "center" }}>
            <span className="ds-headline" style={{ color: "inherit", fontVariantNumeric: "tabular-nums" }}>
              {billed}
            </span>
            <span className="ds-caption" style={{ color: secondary, fontVariantNumeric: "tabular-nums" }}>
              {prices ? (yearly ? c.perMonth(prices.yearlyPerMonth) : c.billedMonthly) : " "}
            </span>
          </span>
        </>
      ) : (
        <>
          {mark}
          <span style={{ flex: 1, minWidth: 0 }}>
            <span style={{ display: "flex", alignItems: "center", gap: "var(--sp-4)", flexWrap: "wrap" }}>
              <span className="ds-headline" style={{ color: "inherit" }}>
                {c.periods[period]}
              </span>
              {badge}
            </span>
            {perMonth}
          </span>
          <span className="ds-headline" style={{ flex: "0 0 auto", color: "inherit", fontVariantNumeric: "tabular-nums" }}>
            {billed}
          </span>
        </>
      )}
    </label>
  );
}

/** Monthly or yearly as a segmented control, for a variant that keeps the plans compact. */
export function PeriodPicker({ value, onChange }: { value: PremiumPeriod; onChange: (period: PremiumPeriod) => void }) {
  const c = useCopy(premiumCopy);
  return (
    <SegmentedControl
      aria-label={c.period}
      onWhite
      options={PERIODS.map((period) => ({ value: period, label: c.periods[period] }))}
      value={value}
      onChange={(next) => onChange(PERIODS.find((p) => p === next) ?? value)}
    />
  );
}

/**
 * The button that takes the money, or — at the fake door — a calm "soon" in
 * its place that takes focus. An error sits above it.
 */
export function CheckoutButton({ checkout, period, tone = "utility" }: { checkout: Checkout; period: PremiumPeriod; tone?: Tone }) {
  const c = useCopy(premiumCopy);
  const t = useT();
  return (
    <>
      {checkout.failed ? (
        <p role="alert" className="ds-caption" style={{ margin: 0, textAlign: "center", color: tone === "brand" ? "var(--white)" : TEXT_DANGER_STRONG }}>
          {t.errors.generic}
        </p>
      ) : null}
      <div role="status">
        {checkout.soon ? (
          <p
            ref={takeFocus}
            tabIndex={-1}
            className="ds-label"
            style={{
              outline: "none",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              gap: "var(--sp-4)",
              height: CTA_H,
              margin: 0,
              borderRadius: "var(--r-pill)",
              background: tone === "brand" ? "color-mix(in srgb, var(--white) 14%, transparent)" : "var(--surface-sunken)",
              color: tone === "brand" ? "var(--white)" : "var(--text-primary)",
            }}
          >
            <Glyph icon={Clock} />
            {c.soon}
          </p>
        ) : (
          <Button
            variant={tone === "brand" ? "onBrand" : "primary"}
            size="lg"
            shape="pill"
            fullWidth
            disabled={!checkout.prices || checkout.pending}
            onClick={() => checkout.buy(period)}
          >
            {c.cta}
          </Button>
        )}
      </div>
    </>
  );
}

/** "Soon" replaces the button that had focus; focus moves onto it rather than falling to the page — a DOM sync, not state. */
function takeFocus(node: HTMLParagraphElement | null) {
  node?.focus({ preventScroll: true });
}

/**
 * Under the button: what is billed, how it renews and that it can be
 * cancelled, then the terms and the refund policy — App Store 3.1.2's and
 * Paddle's disclosures, in every variant.
 */
export function Terms({ prices, period, tone = "utility" }: { prices: PremiumPrices | null; period: PremiumPeriod; tone?: Tone }) {
  const c = useCopy(premiumCopy);
  const color = tone === "brand" ? ON_BRAND_SECONDARY : TEXT_SECONDARY_STRONG;
  return (
    <div style={{ display: "flex", flexDirection: "column", alignItems: "center" }}>
      <p style={{ ...FINE_PRINT, margin: "var(--sp-3) 0 0", textAlign: "center", color, fontVariantNumeric: "tabular-nums", textWrap: "balance" }}>
        {prices ? `${c.price[period](prices.billed[period])}. ` : null}
        {c.renews[period]}
      </p>
      <p style={{ ...FINE_PRINT, display: "flex", justifyContent: "center", gap: "var(--sp-6)", margin: "var(--sp-3) 0 0", color }}>
        {(["terms", "privacy", "refund"] as const).map((page) => (
          <a
            key={page}
            href={`/${page}`}
            target="_blank"
            rel="noopener"
            style={{ ...LINK_HIT, color: "inherit", fontWeight: "inherit", textDecoration: "underline", textUnderlineOffset: 4 }}
          >
            {c.legal[page]}
          </a>
        ))}
      </p>
    </div>
  );
}

/** The terms' type: the micro size in regular text, one step under caption, so the price and renewal fit one line. */
const FINE_PRINT: React.CSSProperties = {
  fontFamily: "var(--font-text)",
  fontSize: "var(--fs-micro)",
  lineHeight: "var(--lh-micro)",
  fontWeight: "var(--fw-regular)",
};

/**
 * A terms link keeps a full-size tap target (`--hit-min` tall) while taking only its text's
 * height in the layout: the padding that makes the target is given back with a negative
 * margin, so the fine print sits tight under the button and close to the screen's edge.
 */
const LINK_HIT: React.CSSProperties = {
  display: "inline-block",
  paddingBlock: "calc((var(--hit-min) - var(--lh-micro)) / 2)",
  marginBlock: "calc((var(--lh-micro) - var(--hit-min)) / 2)",
};

/** The footer's column: error, button, any second action, terms. */
export function FooterStack({ children }: { children: React.ReactNode }) {
  return <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-4)" }}>{children}</div>;
}
