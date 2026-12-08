import type { Plan, PremiumPeriod } from "@/lib/stashh/types";
import type { PaywallVariant } from "./variant";

/**
 * Copy for the Premium sheet. The headlines, the benefit lines and each
 * variant's pitch were drafted with content-writer (GPT-6.1 Sol, Apple voice)
 * and reviewed; the rest is microcopy.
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
    save: (pct: string) => `Save ${pct}%`,
    renews: {
      monthly: "Renews every month. Cancel anytime.",
      yearly: "Renews every year. Cancel anytime.",
    } satisfies Record<PremiumPeriod, string>,
    manage: "Manage subscription",
    legal: { terms: "Terms", privacy: "Privacy", refund: "Refunds" },
    soon: "Premium is coming soon",
    onPremium: "You’re on Premium.",
    until: (date: string) => `Until ${date}`,

    /** A — two plan cards under three benefits. */
    stack: {
      headline: "More Reels become places. Every day.",
      more: (free: string, premium: string) => `${premium} analyses a day instead of ${free}.`,
      fair: "Only analyses that find places count; empty or failed ones are free.",
      keep: "Credits you buy never expire.",
    },
    /** B — the moment the day's free analyses ran out. */
    limit: {
      title: (free: string) => `You’ve used today’s ${free} free analyses.`,
      wait: (when: string) => `Your next free analysis comes back ${when}.`,
      waitButton: "Wait for the free one",
    },
    /** C — full-bleed cobalt, one number. */
    brand: {
      lines: ["Reels a day.", "Places on your map."],
      sub: "Your places and lists stay free. So does your map.",
    },
    /** D — the yearly plan first, priced per day. */
    daily: {
      headline: "More Reels become places. All year.",
      perDay: (price: string) => `Billed yearly. That’s ${price} a day.`,
      toMonthly: "Choose monthly billing",
      toYearly: "Choose yearly billing",
    },
    /** E — their own saved places. */
    yours: {
      headline: (places: string) => `You’ve saved ${places} places from Reels.`,
      pitch: (premium: string) => `With Premium, turn ${premium} Reels a day into places.`,
    },
    /** Development only: the variant switch. */
    variants: { stack: "Plans", limit: "Limit", brand: "Brand", daily: "Daily", yours: "Yours" } satisfies Record<PaywallVariant, string>,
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
    save: (pct: string) => `%${pct} tasarruf`,
    renews: {
      monthly: "Her ay yenilenir. İstediğin zaman iptal edebilirsin.",
      yearly: "Her yıl yenilenir. İstediğin zaman iptal edebilirsin.",
    },
    manage: "Aboneliği yönet",
    legal: { terms: "Koşullar", privacy: "Gizlilik", refund: "İade" },
    soon: "Premium çok yakında geliyor",
    onPremium: "Premium’dasın.",
    until: (date: string) => `${date} tarihine kadar`,

    stack: {
      headline: "Her gün daha çok Reel’den mekan kaydet.",
      more: (free: string, premium: string) => `Günde ${free} yerine ${premium} analiz yap.`,
      fair: "Sadece mekan bulan analizler sayılır; boş veya hatalıysa ücretsiz.",
      keep: "Satın aldığın kredilerin süresi dolmaz.",
    },
    limit: {
      title: (free: string) => `Bugünkü ${free} ücretsiz analiz hakkını kullandın.`,
      wait: (when: string) => `Sıradaki ücretsiz analiz hakkın ${when} açılıyor.`,
      waitButton: "Ücretsiz hakkı bekle",
    },
    brand: {
      lines: ["Reel, her gün.", "Mekanları haritanda."],
      sub: "Mekanların ve listelerin ücretsiz kalır. Haritan da öyle.",
    },
    daily: {
      headline: "Bir yıl boyunca Reel’lerden daha çok mekan kaydet.",
      perDay: (price: string) => `Yıllık ödemeyle günde ${price}.`,
      toMonthly: "Aylık ödemeyi seç",
      toYearly: "Yıllık ödemeyi seç",
    },
    yours: {
      headline: (places: string) => `Reel’lerden ${places} mekan kaydettin.`,
      pitch: (premium: string) => `Premium’la günde ${premium} Reel’den mekan kaydet.`,
    },
    variants: { stack: "Planlar", limit: "Limit", brand: "Marka", daily: "Günlük", yours: "Senin" },
  },
};
