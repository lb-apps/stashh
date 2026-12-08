"use client";

import * as React from "react";
import { Check, Clock, type LucideIcon } from "lucide-react";
import { Badge } from "@/lib/discovery/components/Badge";
import { Button } from "@/lib/discovery/components/Button";
import { Glyph } from "@/lib/discovery/components/Glyph";
import { TEXT_DANGER_STRONG, TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { focusOutline } from "@/lib/discovery/use-pressable";
import { useCopy, useT } from "@/lib/i18n/provider";
import type { PremiumPeriod } from "@/lib/stashh/types";
import type { Checkout, PremiumPrices } from "./checkout";
import { premiumCopy } from "./copy";

/**
 * The parts the Premium sheet is built from: the paywall's checklist, plan
 * cards, button and terms, and the member view's benefits and numerals.
 */

/** Yearly first: it is the one most people keep, and the one the cards pre-select. */
const PERIODS_YEARLY_FIRST: PremiumPeriod[] = ["yearly", "monthly"];
/** The large button's height (Discovery `Button` size `lg`), so "soon" takes its place without a jump. */
const CTA_H = 58;
/** The checklist's checks and the plan cards' radio mark, px. */
const MARK = 24;
/** The edge of a plan card and its radio mark when not chosen, drawn inside so it takes no room. */
const UNCHOSEN_EDGE = "inset 0 0 0 2px var(--grey-300)";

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

/** A filled cobalt check, for the checklist and the chosen plan card. */
function CheckMark() {
  return (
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
          <CheckMark />
          {item}
        </li>
      ))}
    </ul>
  );
}

/**
 * Yearly and monthly as two upright cards side by side — a radio group of
 * native inputs, so arrows and focus work as a form's do. Both stack the same
 * three centred lines: the period, then the billed price grouped with its
 * sub-line (the yearly card's monthly equivalent, or "billed monthly"). The
 * saving rides the yearly card's top edge; the radio mark sits in the corner.
 */
export function PlanOptions({
  value,
  onChange,
  prices,
}: {
  value: PremiumPeriod;
  onChange: (period: PremiumPeriod) => void;
  prices: PremiumPrices | null;
}) {
  const c = useCopy(premiumCopy);
  const name = React.useId();
  return (
    // Room above for the saving on the yearly card's top edge, and a little more, so the cards stand apart from what is above.
    <div
      role="radiogroup"
      aria-label={c.period}
      style={{ display: "grid", gridTemplateColumns: "repeat(2, minmax(0, 1fr))", gap: "var(--sp-5)", paddingTop: "var(--sp-8)" }}
    >
      {PERIODS_YEARLY_FIRST.map((period) => (
        <PlanOption key={period} name={name} period={period} checked={value === period} onChange={onChange} prices={prices} />
      ))}
    </div>
  );
}

function PlanOption({
  name,
  period,
  checked,
  onChange,
  prices,
}: {
  name: string;
  period: PremiumPeriod;
  checked: boolean;
  onChange: (period: PremiumPeriod) => void;
  prices: PremiumPrices | null;
}) {
  const c = useCopy(premiumCopy);
  const [focused, setFocused] = React.useState(false);
  const yearly = period === "yearly";
  // A no-break space holds a price's line while the prices load, so the card does not jump.
  const billed = prices ? prices.billed[period] : " ";
  const sub = prices ? (yearly ? c.perMonth(prices.yearlyPerMonth) : c.billedMonthly) : " ";

  return (
    <label
      style={{
        position: "relative",
        display: "flex",
        flexDirection: "column",
        alignItems: "center",
        textAlign: "center",
        gap: "var(--sp-5)",
        minHeight: "var(--hit-min)",
        padding: "var(--sp-9) var(--sp-7) var(--sp-7)",
        borderRadius: "var(--r-card-lg)",
        background: "var(--surface-card)",
        // Both cards are white: the chosen one lifts on its shadow, the other is outlined (the owner's call:
        // an edge, not a grey fill, reads as "not chosen"). Inset, so choosing a card never moves its contents.
        boxShadow: checked ? "var(--sh-card-lg)" : UNCHOSEN_EDGE,
        color: "var(--text-primary)",
        cursor: "pointer",
        transition: "box-shadow var(--dur-fast) var(--ease-out)",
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
      {yearly && prices ? (
        <span style={{ position: "absolute", top: 0, left: "50%", transform: "translate(-50%, -50%)" }}>
          <Badge tone="cobalt">{c.save(prices.savePercent)}</Badge>
        </span>
      ) : null}
      <span style={{ position: "absolute", top: "var(--sp-6)", right: "var(--sp-6)" }}>
        {checked ? (
          <CheckMark />
        ) : (
          <span aria-hidden="true" style={{ display: "block", width: MARK, height: MARK, borderRadius: "var(--r-circle)", boxShadow: UNCHOSEN_EDGE }} />
        )}
      </span>
      <span className="ds-label" style={{ color: "inherit" }}>
        {c.periods[period]}
      </span>
      {/* The price and its sub-line read as one group, set apart from the period above. */}
      <span style={{ display: "flex", flexDirection: "column", alignItems: "center" }}>
        <span className="ds-headline" style={{ color: "inherit", fontVariantNumeric: "tabular-nums" }}>
          {billed}
        </span>
        <span className="ds-caption" style={{ color: TEXT_SECONDARY_STRONG, fontVariantNumeric: "tabular-nums" }}>
          {sub}
        </span>
      </span>
    </label>
  );
}

/**
 * The button that takes the money, or — at the fake door — a calm "soon" in
 * its place that takes focus. An error sits above it.
 */
export function CheckoutButton({ checkout, period }: { checkout: Checkout; period: PremiumPeriod }) {
  const c = useCopy(premiumCopy);
  const t = useT();
  return (
    <>
      {checkout.failed ? (
        <p role="alert" className="ds-caption" style={{ margin: 0, textAlign: "center", color: TEXT_DANGER_STRONG }}>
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
              background: "var(--surface-sunken)",
              color: "var(--text-primary)",
            }}
          >
            <Glyph icon={Clock} />
            {c.soon}
          </p>
        ) : (
          <Button variant="primary" size="lg" shape="pill" fullWidth disabled={!checkout.prices || checkout.pending} onClick={() => checkout.buy(period)}>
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
 * cancelled, then the terms and the refund policy — Paddle's disclosures.
 */
export function Terms({ prices, period }: { prices: PremiumPrices | null; period: PremiumPeriod }) {
  const c = useCopy(premiumCopy);
  return (
    <div style={{ display: "flex", flexDirection: "column", alignItems: "center", color: TEXT_SECONDARY_STRONG }}>
      <p style={{ ...FINE_PRINT, margin: "var(--sp-3) 0 0", textAlign: "center", fontVariantNumeric: "tabular-nums", textWrap: "balance" }}>
        {prices ? `${c.price[period](prices.billed[period])}. ` : null}
        {c.renews[period]}
      </p>
      <p style={{ ...FINE_PRINT, display: "flex", justifyContent: "center", gap: "var(--sp-6)", margin: "var(--sp-3) 0 0" }}>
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

/** The footer's column: error, button, terms. */
export function FooterStack({ children }: { children: React.ReactNode }) {
  return <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-4)" }}>{children}</div>;
}
