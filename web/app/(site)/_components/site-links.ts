/**
 * The public site's pages a visitor must always be able to reach: prices and
 * the legal documents. Paddle's website review looks for each of them in the
 * navigation, so every footer on stashh.me lists them from here.
 */
export const SITE_LINKS = [
  { href: "/pricing", label: "Fiyatlar" },
  { href: "/terms", label: "Kullanım koşulları" },
  { href: "/refund", label: "İade politikası" },
  { href: "/privacy", label: "Gizlilik politikası" },
  { href: "/data-deletion", label: "Verilerini sildir" },
] as const;

export type SitePath = (typeof SITE_LINKS)[number]["href"];

/** How a visitor reaches us; Paddle's review wants it one tap from the homepage. */
export const CONTACT_EMAIL = "info.littlebigapps@gmail.com";
