import Link from "next/link";
import { SITE_LINKS, type SitePath } from "./site-links";

/**
 * The footer every public page shares: prices and the legal documents, minus
 * the page the visitor is on. Each link keeps a 44 px target.
 */
export function SiteFooter({ current, className }: { current?: SitePath; className?: string }) {
  return (
    <footer className={className}>
      <nav aria-label="Stashh" className="flex flex-wrap items-center justify-center gap-x-1 text-caption">
        {SITE_LINKS.filter((link) => link.href !== current).map((link) => (
          <Link
            key={link.href}
            className="inline-flex min-h-11 items-center px-3 underline underline-offset-4"
            href={link.href}
          >
            {link.label}
          </Link>
        ))}
      </nav>
    </footer>
  );
}
