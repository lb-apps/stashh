import type { Metadata } from "next";
import { PlacesPage } from "@/components/ops/pages/places-page";

export const metadata: Metadata = { title: "Places" };

export default function Page() {
  return <PlacesPage />;
}
