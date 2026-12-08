import type { Plan, PremiumPeriod } from "@/lib/stashh/types";

/**
 * Copy for the Premium sheet. The headlines and benefit lines were drafted
 * with content-writer (GPT-6.1 Sol, Apple voice) and reviewed; the rest is
 * microcopy.
 */
export const premiumCopy = {
  en: {
    title: "Premium",
    headline: "More Reels become places on your map each day.",
    plans: { free: "Free", premium: "Premium" } satisfies Record<Plan, string>,
    perDay: "analyses a day",
    allowance: "Only analyses that find places count; empty or failed ones are free.",
    credits: "Once your daily allowance runs out, each analysis uses 1 credit.",
    period: "Billing period",
    periods: { monthly: "Monthly", yearly: "Yearly" } satisfies Record<PremiumPeriod, string>,
    cta: "Get Premium",
    price: {
      monthly: (price: string) => `${price} / month`,
      yearly: (price: string) => `${price} / year`,
    } satisfies Record<PremiumPeriod, (price: string) => string>,
    perMonth: (price: string) => `${price} / month`,
    billedMonthly: "Billed monthly",
    save: (pct: string) => `Save ${pct}%`,
    renews: {
      monthly: "Renews monthly, cancel anytime.",
      yearly: "Renews yearly, cancel anytime.",
    } satisfies Record<PremiumPeriod, string>,
    manage: "Manage subscription",
    legal: { terms: "Terms", privacy: "Privacy", refund: "Refunds" },
    soon: "Premium is coming soon",
    onPremium: "You’re on Premium.",
    until: (date: string) => `Until ${date}`,

    /** Right after the purchase. */
    welcome: {
      title: "Welcome to Premium!",
      sub: (count: string) => `Now ${count} Reel analyses every day.`,
      done: "Back to my map",
    },

    /** The paywall: the headline in the wheel and its three-line checklist. */
    offer: {
      headline: "Save more places every day.",
      more: (free: string, premium: string) => `${premium} analyses a day instead of ${free}.`,
      fair: "Only analyses that find places count.",
      cancel: "Cancel anytime.",
    },
  },
  tr: {
    title: "Premium",
    headline: "Her gün daha çok Reel haritanda mekana dönüşür.",
    plans: { free: "Ücretsiz", premium: "Premium" },
    perDay: "günlük analiz",
    allowance: "Sadece mekan bulan analiz sayılır; boşsa ya da hata verirse ücretsiz.",
    credits: "Günlük hakkın bitince her analiz 1 kredi kullanır.",
    period: "Ödeme dönemi",
    periods: { monthly: "Aylık", yearly: "Yıllık" },
    cta: "Premium’a geç",
    price: {
      monthly: (price: string) => `${price} / ay`,
      yearly: (price: string) => `${price} / yıl`,
    },
    perMonth: (price: string) => `${price} / ay`,
    billedMonthly: "Her ay faturalanır",
    save: (pct: string) => `%${pct} tasarruf`,
    renews: {
      monthly: "Her ay yenilenir, istediğin an iptal et.",
      yearly: "Her yıl yenilenir, istediğin an iptal et.",
    },
    manage: "Aboneliği yönet",
    legal: { terms: "Koşullar", privacy: "Gizlilik", refund: "İade" },
    soon: "Premium çok yakında geliyor",
    onPremium: "Premium’dasın.",
    until: (date: string) => `${date} tarihine kadar`,

    welcome: {
      title: "Premium’a hoş geldin!",
      sub: (count: string) => `Artık her gün ${count} Reel analizi.`,
      done: "Haritama dön",
    },

    offer: {
      headline: "Her gün daha çok mekan kaydet.",
      more: (free: string, premium: string) => `Günde ${free} yerine ${premium} analiz yap.`,
      fair: "Sadece mekan bulan analizler sayılır.",
      cancel: "İstediğin an iptal et.",
    },
  },
};
