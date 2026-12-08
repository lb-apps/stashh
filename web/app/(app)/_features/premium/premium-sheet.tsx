"use client";

import * as React from "react";
import { Coins, SearchCheck } from "lucide-react";
import { track } from "@/lib/analytics/analytics";
import type { PaywallSource } from "@/lib/analytics/events";
import { ButtonLink } from "@/lib/discovery/components/Button";
import { MicroLabel } from "@/lib/discovery/components/MicroLabel";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { useCopy, useIntlLocale, useT } from "@/lib/i18n/provider";
import { formatCount, formatDay } from "@/lib/stashh/format";
import { useBilling, useSubscriptionManagementUrl } from "@/lib/stashh/queries";
import type { BillingStatus, Plan } from "@/lib/stashh/types";
import { QuietNote, SheetBody, SheetTitle } from "../shell/sheet-parts";
import { usePremiumCheckout } from "./checkout";
import { premiumCopy } from "./copy";
import { Benefit, numeral } from "./offer-parts";
import { usePaywallPreview, type PaywallVariant } from "./variant";
import { BrandPaywall } from "./variants/brand";
import { DailyPaywall } from "./variants/daily";
import { LimitPaywall } from "./variants/limit";
import { StackPaywall } from "./variants/stack";
import { YoursPaywall } from "./variants/yours";

/** How far ahead a preview as free puts the next free analysis when the account has none pending (ms). */
const PREVIEW_NEXT_FREE_MS = 4 * 60 * 60 * 1000;

/**
 * Premium: the paywall for someone on free, their plan for someone on
 * Premium. Five paywall designs are built side by side until the owner picks
 * one (`variant.ts`); each is composed from `offer-parts` and sells through
 * the same `usePremiumCheckout`.
 */
export function PremiumSheet({ source }: { source: PaywallSource }) {
  const c = useCopy(premiumCopy);
  const t = useT();
  const billing = useBilling();
  const { variant, asFree } = usePaywallPreview();
  const [previewNextFree] = React.useState(() => new Date(Date.now() + PREVIEW_NEXT_FREE_MS).toISOString());
  const seen = React.useRef(false);

  // Reported once the sheet is on screen, once per presentation (Strict Mode re-runs effects in development).
  React.useEffect(() => {
    if (seen.current) return;
    seen.current = true;
    track("paywall_viewed", { source });
  }, [source]);

  const status = billing.data && asFree ? previewAsFree(billing.data, previewNextFree) : billing.data;
  if (!status) {
    return (
      <>
        <SheetTitle title={c.title} />
        {billing.isError ? (
          <SheetBody>
            <QuietNote>{t.errors.generic}</QuietNote>
          </SheetBody>
        ) : null}
      </>
    );
  }
  return status.plan === "premium" ? <Member status={status} /> : <Paywall variant={variant} status={status} />;
}

/**
 * How the page sheet presenting Premium is drawn: cobalt for the brand
 * variant's paywall, which commits the whole screen to brand mode; the
 * utility sheet for everything else, the Premium member's view included.
 */
export function usePremiumSheetTone(): "utility" | "brand" {
  const { variant, asFree } = usePaywallPreview();
  const plan = useBilling().data?.plan;
  return variant === "brand" && plan !== undefined && (plan !== "premium" || asFree) ? "brand" : "utility";
}

function Paywall({ variant, status }: { variant: PaywallVariant; status: BillingStatus }) {
  const checkout = usePremiumCheckout(status);
  switch (variant) {
    case "stack":
      return <StackPaywall status={status} checkout={checkout} />;
    case "limit":
      return <LimitPaywall status={status} checkout={checkout} />;
    case "brand":
      return <BrandPaywall status={status} checkout={checkout} />;
    case "daily":
      return <DailyPaywall status={status} checkout={checkout} />;
    case "yours":
      return <YoursPaywall status={status} checkout={checkout} />;
  }
}

/** Development only: the account as a free one that has just spent today's allowance. */
function previewAsFree(status: BillingStatus, nextFree: string): BillingStatus {
  const free = status.plan_limits.free;
  return { ...status, plan: "free", plan_source: "default", plan_expires_at: null, daily_limit: free, used_today: free, next_free_at: status.next_free_at ?? nextFree };
}

/** Someone on Premium: what each plan allows a day, their plan, until when and — when bought — where to change it. */
function Member({ status }: { status: BillingStatus }) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  return (
    <>
      <SheetTitle title={c.title} sub={c.headline} />
      <SheetBody gap="var(--sp-9)">
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: "var(--sp-5)" }}>
          <PlanTile plan="free" limit={status.plan_limits.free} />
          <PlanTile plan="premium" limit={status.plan_limits.premium} />
        </div>
        <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-7)" }}>
          <Benefit icon={SearchCheck}>{c.allowance}</Benefit>
          <Benefit icon={Coins}>{c.credits}</Benefit>
        </div>
      </SheetBody>
      <ScreenFooter>
        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: "var(--sp-6)" }}>
          <div role="status" style={{ textAlign: "center" }}>
            <p className="ds-headline" style={{ margin: 0 }}>
              {c.onPremium}
            </p>
            {status.plan_expires_at ? (
              <p className="ds-caption" style={{ margin: 0, color: TEXT_SECONDARY_STRONG }}>
                {c.until(formatDay(status.plan_expires_at, locale))}
              </p>
            ) : null}
          </div>
          {status.plan_source === "revenuecat" ? <ManageSubscription /> : null}
        </div>
      </ScreenFooter>
    </>
  );
}

/** One plan and its daily allowance. Premium stands up off the sheet; free sits in it. */
function PlanTile({ plan, limit }: { plan: Plan; limit: number }) {
  const c = useCopy(premiumCopy);
  const locale = useIntlLocale();
  const raised = plan === "premium";
  return (
    <div
      style={{
        padding: "var(--sp-8)",
        borderRadius: "var(--r-card-lg)",
        background: raised ? "var(--surface-card)" : "var(--surface-sunken)",
        boxShadow: raised ? "var(--sh-card-lg)" : "none",
      }}
    >
      <MicroLabel as="h3" tone={raised ? "primary" : "secondary"} style={{ margin: 0 }}>
        {c.plans[plan]}
      </MicroLabel>
      <p style={{ ...numeral("display-1"), marginTop: "var(--sp-2)", color: "var(--text-primary)" }}>{formatCount(limit, locale)}</p>
      <p className="ds-caption" style={{ margin: 0, color: TEXT_SECONDARY_STRONG }}>
        {c.perDay}
      </p>
    </div>
  );
}

/** Paddle's portal, through RevenueCat; shown once the link is known. */
function ManageSubscription() {
  const c = useCopy(premiumCopy);
  const url = useSubscriptionManagementUrl(true).data;
  return url ? (
    <ButtonLink href={url} target="_blank" rel="noopener noreferrer" variant="ghost" size="md" shape="pill">
      {c.manage}
    </ButtonLink>
  ) : null;
}
