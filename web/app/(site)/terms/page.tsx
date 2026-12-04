import type { Metadata } from "next";
import { LegalPage } from "../_components/legal-page";
import Content from "./content.mdx";

export const metadata: Metadata = {
  title: "Kullanım koşulları",
  description:
    "Stashh'i kullanma kuralları: planlar, günlük analiz hakkı, krediler, Premium aboneliği, Paddle ile ödeme, iptal ve iade.",
  alternates: { canonical: "/terms" },
};

export default function TermsPage() {
  return (
    <LegalPage current="/terms">
      <Content />
    </LegalPage>
  );
}
