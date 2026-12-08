"use client";

import * as React from "react";
import { animate, motion, useMotionValue, useReducedMotion, useTransform } from "motion/react";
import { Button } from "@/lib/discovery/components/Button";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { motionToken } from "@/lib/discovery/token-values";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount, formatDay } from "@/lib/stashh/format";
import type { BillingStatus } from "@/lib/stashh/types";
import { useCloseScreen } from "../shell/sheet-state";
import { SheetBody, SheetTitle } from "../shell/sheet-parts";
import { ConfettiBurst } from "./confetti";
import { premiumCopy } from "./copy";
import { numeral } from "./offer-parts";
import { PlacesWheel } from "./places-wheel";

/**
 * The welcome's timing, in seconds: the daily allowance starts counting up from free's once the
 * screen has settled, takes `count`, and the confetti bursts as it lands.
 */
const BEAT = { settle: 0.25, count: 0.9 } as const;

/**
 * Right after the purchase, once: the paywall's wheel of the person's places again, now round
 * "Welcome to Premium", confetti bursting from behind it, the daily allowance counting up from
 * free's to Premium's, when the plan renews, and the way back to the map.
 */
export function Welcome({ status }: { status: BillingStatus }) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const close = useCloseScreen();
  const day = status.plan_expires_at ? formatDay(status.plan_expires_at, locale) : null;

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-7)" end="var(--sp-10)" center>
        <div style={{ position: "relative" }}>
          <PlacesWheel>
            <h2 className="ds-title-1" style={{ margin: 0, fontWeight: "var(--fw-bold)", textWrap: "balance" }}>
              {c.welcome.title}
            </h2>
          </PlacesWheel>
          {/* From the middle of the headline's two lines. */}
          <ConfettiBurst delay={BEAT.settle + BEAT.count} style={{ left: "50%", bottom: "var(--lh-title-1)" }} />
        </div>
        <div style={{ textAlign: "center" }}>
          <Allowance from={status.plan_limits.free} to={status.plan_limits.premium} />
          <p className="ds-caption" style={{ margin: 0, color: TEXT_SECONDARY_STRONG }}>
            {c.perDay}
          </p>
        </div>
        {day ? (
          <p className="ds-body" style={{ margin: 0, textAlign: "center", color: TEXT_SECONDARY_STRONG }}>
            {status.plan_source === "revenuecat" ? c.welcome.renews(day) : c.until(day)}
          </p>
        ) : null}
      </SheetBody>
      <ScreenFooter>
        <Button variant="primary" size="lg" shape="pill" fullWidth onClick={() => close()}>
          {c.welcome.done}
        </Button>
      </ScreenFooter>
    </>
  );
}

/**
 * Premium's daily allowance in rounded numerals, counting up from free's on Discovery's ease-out
 * and landing with its spring. Screen readers get the final number only; people who ask for
 * reduced motion see it at once.
 */
function Allowance({ from, to }: { from: number; to: number }) {
  const locale = useIntlLocale();
  const reduceMotion = useReducedMotion();
  const count = useMotionValue(reduceMotion ? to : from);
  const shown = useTransform(count, (n) => formatCount(Math.round(n), locale));

  React.useEffect(() => {
    if (reduceMotion) {
      count.set(to);
      return;
    }
    const controls = animate(count, to, { duration: BEAT.count, delay: BEAT.settle, ease: motionToken("--dur", "--ease-out").ease });
    return () => controls.stop();
  }, [count, to, reduceMotion]);

  const land = motionToken("--dur-slow", "--ease-spring");
  return (
    <p style={{ ...numeral("display-1"), color: "var(--text-primary)" }}>
      <motion.span
        aria-hidden="true"
        style={{ display: "inline-block" }}
        animate={reduceMotion ? undefined : { scale: [1, 1.18, 1] }}
        transition={{ duration: land.duration, delay: BEAT.settle + BEAT.count, ease: land.ease }}
      >
        {shown}
      </motion.span>
      <span className="sr-only">{formatCount(to, locale)}</span>
    </p>
  );
}
