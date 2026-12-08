"use client";

import * as React from "react";
import { track } from "@/lib/analytics/analytics";
import { useSignedInUserId } from "@/lib/auth/session";
import { PREMIUM_LIST_PRICES } from "@/lib/billing/list-prices";
import { publicEnv } from "@/lib/env";
import { useIntlLocale } from "@/lib/i18n/provider";
import { StashhApiError } from "@/lib/stashh/api";
import { formatMoney } from "@/lib/stashh/format";
import { useMockPurchase, usePremiumPurchase } from "@/lib/stashh/mutations";
import { usePremiumOffers } from "@/lib/stashh/queries";
import type { BillingStatus, PremiumPeriod } from "@/lib/stashh/types";

/** Both prices of Premium, formatted for the reader, and what the yearly one comes to. */
export interface PremiumPrices {
  /** The billed amounts: "₺129,99", "₺999,99". */
  billed: Record<PremiumPeriod, string>;
  /** The yearly price spread over twelve months and over a year's days. */
  yearlyPerMonth: string;
  yearlyPerDay: string;
  /** What yearly saves against twelve monthly payments, as a whole percent ("36"). */
  savePercent: string;
}

/**
 * The way into Premium every paywall variant shares. Where purchases are on, the prices come from
 * RevenueCat's `default` offering and `buy` opens Paddle's checkout; elsewhere (production, until
 * Paddle is live) the prices are the published list prices and `buy` is the owner's mock purchase
 * or a fake door that turns into "soon" — the tap is the interest we measure.
 */
export interface Checkout {
  /** Null while the live prices load; the button waits for them. */
  prices: PremiumPrices | null;
  buy: (period: PremiumPeriod) => void;
  pending: boolean;
  failed: boolean;
  /** The fake door was tapped, or mock purchases were switched off meanwhile. */
  soon: boolean;
}

export function usePremiumCheckout(status: BillingStatus): Checkout {
  const locale = useIntlLocale();
  const userId = useSignedInUserId();
  const live = Boolean(publicEnv.revenueCatApiKey);
  const offers = usePremiumOffers();
  const purchase = usePremiumPurchase();
  const mock = useMockPurchase();
  const [interested, setInterested] = React.useState(false);

  const amounts = live
    ? offers.data
      ? { currency: offers.data.monthly.currency, monthly: offers.data.monthly.amountMicros, yearly: offers.data.yearly.amountMicros }
      : null
    : { currency: PREMIUM_LIST_PRICES.currency, ...PREMIUM_LIST_PRICES.amountMicros };
  const prices = amounts ? pricesFor(amounts, locale) : null;

  if (live) {
    return {
      prices,
      pending: purchase.isPending,
      failed: offers.isError || (offers.isSuccess && !offers.data) || purchase.isError,
      soon: false,
      buy: (period) => {
        const offer = offers.data?.[period];
        if (!offer || !userId) return;
        track("premium_plan_selected", { period, available: true });
        purchase.mutate({ userId, offer, language: locale.split("-")[0] ?? locale });
      },
    };
  }

  const unavailable = mock.error instanceof StashhApiError && mock.error.code === "PURCHASES_UNAVAILABLE";
  return {
    prices,
    pending: mock.isPending,
    failed: mock.isError && !unavailable,
    soon: interested || unavailable,
    buy: (period) => {
      track("premium_plan_selected", { period, available: status.mock_purchases });
      if (status.mock_purchases) mock.mutate(period);
      else setInterested(true);
    },
  };
}

function pricesFor(amounts: { currency: string; monthly: number; yearly: number }, locale: string): PremiumPrices {
  const money = (micros: number) => formatMoney(Math.round(micros), amounts.currency, locale);
  return {
    billed: { monthly: money(amounts.monthly), yearly: money(amounts.yearly) },
    yearlyPerMonth: money(amounts.yearly / 12),
    yearlyPerDay: money(amounts.yearly / 365),
    savePercent: String(Math.round((1 - amounts.yearly / (12 * amounts.monthly)) * 100)),
  };
}
