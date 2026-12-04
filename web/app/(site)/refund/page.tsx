import type { Metadata } from "next";
import { LegalPage } from "../_components/legal-page";
import Content from "./content.mdx";

export const metadata: Metadata = {
  title: "İade politikası",
  description:
    "Stashh Premium ödemeleri iade edilmez; aboneliğini istediğin zaman iptal edebilir, ödediğin dönemin sonuna kadar Premium'u kullanırsın.",
  alternates: { canonical: "/refund" },
};

export default function RefundPage() {
  return (
    <LegalPage current="/refund">
      <Content />
    </LegalPage>
  );
}
