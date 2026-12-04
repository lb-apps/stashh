import type { Metadata } from "next";
import { LegalPage } from "../_components/legal-page";
import Content from "./content.mdx";

export const metadata: Metadata = {
  title: "İade politikası",
  description:
    "Stashh Premium ödemelerinin her biri 14 gün içinde koşulsuz, tam olarak iade edilir. İadeyi Paddle'dan ya da bize yazarak isteyebilirsin.",
  alternates: { canonical: "/refund" },
};

export default function RefundPage() {
  return (
    <LegalPage current="/refund">
      <Content />
    </LegalPage>
  );
}
