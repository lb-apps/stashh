import Link from "next/link";
import { CONTACT_EMAIL, SITE_LINKS, type SitePath } from "./site-links";

const LINK_CLASS = "inline-flex min-h-11 items-center px-3 underline underline-offset-4";

/**
 * The footer every public page shares: prices, the legal documents (minus the
 * page the visitor is on) and a contact address. Each link keeps a 44 px target.
 */
export function SiteFooter({ current, className }: { current?: SitePath; className?: string }) {
  return (
    <footer className={className}>
      <nav aria-label="Stashh" className="flex flex-wrap items-center justify-center gap-x-1 text-caption">
        {SITE_LINKS.filter((link) => link.href !== current).map((link) => (
          <Link key={link.href} className={LINK_CLASS} href={link.href}>
            {link.label}
          </Link>
        ))}
        <a className={LINK_CLASS} href={`mailto:${CONTACT_EMAIL}`}>
          İletişim
        </a>
      </nav>
    </footer>
  );
}
