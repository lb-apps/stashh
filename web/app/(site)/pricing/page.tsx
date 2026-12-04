import type { Metadata } from "next";
import { CalendarX, Gauge, SearchCheck, type LucideIcon } from "lucide-react";
import { getPlanLimits } from "@/lib/billing/plans";
import { PREMIUM_LIST_PRICES } from "@/lib/billing/list-prices";
// Direct paths, not the barrel — see app/(site)/page.tsx.
import { Card } from "@/lib/discovery/components/Card";
import { MicroLabel } from "@/lib/discovery/components/MicroLabel";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { formatCount, formatMoney } from "@/lib/stashh/format";
import type { Plan } from "@/lib/stashh/types";
import { InstagramCta } from "../_components/instagram-cta";
import { SiteFooter } from "../_components/site-footer";
import { SiteHeader } from "../_components/site-header";

// The allowances are re-read from the backend at most every 5 minutes (PLAN_LIMITS_REVALIDATE).
export const revalidate = 300;

const LOCALE = "tr-TR";
/** Secondary text on bone: `--text-secondary` is under 3:1 there. */
const SECONDARY = { color: TEXT_SECONDARY_STRONG };

export const metadata: Metadata = {
  title: { absolute: "Stashh Premium fiyatları" },
  description:
    "Stashh Premium ile Instagram Reel’lerindeki mekânları bul, her gün daha çok analiz yap. Aylık veya yıllık aboneliğini istediğin zaman iptal et.",
  alternates: { canonical: "/pricing" },
};

// Copy drafted with content-writer (GPT-6.1 Sol, Apple voice) and reviewed.
const copy = {
  headline: "Planını seç. Mekânlarını bul.",
  sub: "Instagram’da @stashh.me’ye Reel gönder; içindeki mekânları bulup sana listeleyelim.",
  plans: { free: "Ücretsiz", premium: "Premium" } satisfies Record<Plan, string>,
  perDay: "günlük analiz",
  lines: {
    free: "Hakkın bitince görevlerle kazandığın kredileri kullan.",
    premium: "Aylık veya yıllık aboneliğin otomatik yenilenir.",
  } satisfies Record<Plan, string>,
  monthly: (price: string) => `${price} / ay`,
  yearly: (price: string) => `veya ${price} / yıl`,
  includesTitle: "Premium’a dahil olanlar",
  includes: [
    { icon: Gauge, text: "Her gün daha çok analiz yap; hakkın son 24 saate göre hesaplanır." },
    { icon: SearchCheck, text: "Sadece mekân bulan analiz sayılır; boşsa ya da hata verirse ücretsiz." },
    { icon: CalendarX, text: "“Aboneliği yönet”ten istediğin zaman iptal edebilirsin." },
  ] satisfies { icon: LucideIcon; text: string }[],
  howTitle: "Premium’a geç",
  how: "Instagram’da @stashh.me ile konuşmandaki “Haritanda aç” bağlantısından haritanı aç, ardından Premium’u seç. Ödemeyi Paddle alır.",
  taxNote: "Türkiye fiyatlarına KDV dahildir; diğer ülkelerde ödeme sırasında yerel fiyat ve vergi gösterilir.",
  cta: "Instagram’da yaz",
};

/**
 * What Stashh is, what each plan allows a day and what Premium costs: the page Paddle's
 * review reads, and where the footer's "Fiyatlar" leads. Utility mode. Premium is bought
 * in the app, so the one action is the DM that leads there.
 */
export default async function PricingPage() {
  const limits = await getPlanLimits();
  const price = (period: "monthly" | "yearly") =>
    formatMoney(PREMIUM_LIST_PRICES.amountMicros[period], PREMIUM_LIST_PRICES.currency, LOCALE);

  return (
    <div className="ds-mode-utility flex min-h-dvh flex-col">
      <SiteHeader />

      <main className="mx-auto flex w-full max-w-3xl flex-1 flex-col gap-10 px-4 py-6 sm:px-gutter-web sm:py-10">
        <div className="flex flex-col gap-3">
          <h1 className="ds-display-2 m-0 text-balance">{copy.headline}</h1>
          <p className="ds-body-lg m-0 text-pretty" style={SECONDARY}>{copy.sub}</p>
        </div>

        <div className="grid grid-cols-1 gap-5 sm:grid-cols-2">
          <PlanCard plan="free" limit={limits?.free ?? null} />
          <PlanCard plan="premium" limit={limits?.premium ?? null}>
            <div className="mt-auto pt-6">
              <p className="ds-headline m-0 tabular-nums">{copy.monthly(price("monthly"))}</p>
              <p className="ds-caption m-0 tabular-nums" style={SECONDARY}>{copy.yearly(price("yearly"))}</p>
            </div>
          </PlanCard>
        </div>

        <section aria-labelledby="includes" className="flex flex-col gap-5">
          <h2 id="includes" className="ds-headline m-0">
            {copy.includesTitle}
          </h2>
          <ul className="m-0 flex list-none flex-col gap-4 p-0">
            {copy.includes.map(({ icon: Icon, text }) => (
              <li key={text} className="ds-body flex gap-4">
                {/* Glyph's spec (20 px, stroke 2.25), drawn here: Glyph is a client component and cannot take an icon from a server page. */}
                <Icon aria-hidden size={20} strokeWidth={2.25} className="mt-0.5 shrink-0 text-cobalt-500" />
                <span>{text}</span>
              </li>
            ))}
          </ul>
        </section>

        <section aria-labelledby="how" className="flex flex-col gap-3">
          <h2 id="how" className="ds-headline m-0">
            {copy.howTitle}
          </h2>
          <p className="ds-body m-0 text-pretty">{copy.how}</p>
          <p className="ds-caption m-0 text-pretty" style={SECONDARY}>{copy.taxNote}</p>
          <div className="pt-3">
            <InstagramCta surface="pricing" variant="primary" fullWidth>
              {copy.cta}
            </InstagramCta>
          </div>
        </section>
      </main>

      <SiteFooter current="/pricing" className="mx-auto w-full max-w-3xl px-4 pb-8 sm:px-gutter-web" />
    </div>
  );
}

/**
 * One plan and its daily allowance. Premium stands up off the page on white; Free sits in it,
 * as on the in-app Premium sheet. Without the allowances (backend unreachable) the numeral row
 * is left out rather than guessed.
 */
function PlanCard({ plan, limit, children }: { plan: Plan; limit: number | null; children?: React.ReactNode }) {
  const raised = plan === "premium";
  return (
    <Card
      tone={raised ? "white" : "sunken"}
      elevation={raised ? "lg" : "none"}
      radius="var(--r-card-lg)"
      padding="var(--sp-8)"
      style={{ display: "flex", flexDirection: "column" }}
    >
      <MicroLabel as="h2" tone={raised ? "cobalt" : "secondary"} style={{ margin: 0 }}>
        {copy.plans[plan]}
      </MicroLabel>
      {limit !== null ? (
        <p className="m-0 mt-2">
          <span className="ds-numeric block text-display-1 text-ink-primary">
            {formatCount(limit, LOCALE)}
          </span>
          <span className="ds-caption" style={SECONDARY}>{copy.perDay}</span>
        </p>
      ) : null}
      <p className="ds-body m-0 mt-4 text-pretty">{copy.lines[plan]}</p>
      {children}
    </Card>
  );
}
