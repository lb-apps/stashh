"use client";

import { Button } from "@/lib/discovery/components/Button";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { formatCount } from "@/lib/stashh/format";
import type { BillingStatus } from "@/lib/stashh/types";
import { useCloseScreen } from "../shell/sheet-state";
import { SheetBody, SheetTitle } from "../shell/sheet-parts";
import { ConfettiBurst } from "./confetti";
import { premiumCopy } from "./copy";
import { PlacesRows } from "./places-rows";

/** Seconds after the welcome mounts that the confetti bursts: once the sheet has settled. */
const BURST_DELAY = 0.35;

/**
 * Right after the purchase, once: the person's places sliding by in rows that fill the sheet
 * above "Welcome to Premium!", confetti bursting from the headline, one sentence on what Premium
 * now gives them each day, and the way back to the map.
 */
export function Welcome({ status }: { status: BillingStatus }) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const close = useCloseScreen();

  return (
    <>
      <SheetTitle title={c.title} />
      <SheetBody gap="var(--sp-9)" end="var(--sp-10)" center>
        <PlacesRows />
        <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-3)", textAlign: "center" }}>
          <div style={{ position: "relative" }}>
            <h2 className="ds-title-1" style={{ margin: 0, fontWeight: "var(--fw-bold)", textWrap: "balance" }}>
              {c.welcome.title}
            </h2>
            {/* From the middle of the headline. */}
            <ConfettiBurst delay={BURST_DELAY} style={{ left: "50%", top: "50%" }} />
          </div>
          <p className="ds-body-lg" style={{ margin: 0, color: TEXT_SECONDARY_STRONG, textWrap: "balance" }}>
            {c.welcome.sub(formatCount(status.plan_limits.premium, locale))}
          </p>
        </div>
      </SheetBody>
      <ScreenFooter>
        <Button variant="primary" size="lg" shape="pill" fullWidth onClick={() => close()}>
          {c.welcome.done}
        </Button>
      </ScreenFooter>
    </>
  );
}
