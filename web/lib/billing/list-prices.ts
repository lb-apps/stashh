import type { PremiumPeriod } from "@/lib/stashh/types";

/**
 * Premium's Türkiye prices, VAT included, as the public pricing page lists them. The checkout
 * itself always takes its prices from RevenueCat's `default` offering, so these must equal the
 * live Paddle prices: change them in the same step as the Paddle prices.
 */
export const PREMIUM_LIST_PRICES = {
  currency: "TRY",
  amountMicros: { monthly: 129_990_000, yearly: 999_990_000 },
} as const satisfies { currency: string; amountMicros: Record<PremiumPeriod, number> };
