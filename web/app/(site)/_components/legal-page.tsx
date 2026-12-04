// Direct path, not the barrel — see app/(site)/page.tsx.
import { Card } from "@/lib/discovery/components/Card";
import { SiteFooter } from "./site-footer";
import { SiteHeader } from "./site-header";
import type { SitePath } from "./site-links";

/**
 * Utility-mode frame for a legal document: bone base, the document on a white
 * Discovery card at a readable measure, the wordmark home, and the site's
 * footer with the other pages. The document itself is MDX, styled by
 * `mdx-components.tsx`.
 */
export function LegalPage({ children, current }: { children: React.ReactNode; current: SitePath }) {
  return (
    <div className="ds-mode-utility flex min-h-dvh flex-col">
      <SiteHeader />

      <main className="mx-auto w-full max-w-3xl flex-1 px-4 py-6 sm:px-gutter-web sm:py-10">
        <Card padding={0}>
          <article className="mx-auto max-w-[68ch] px-6 py-8 break-words sm:px-12 sm:py-12">
            {children}
          </article>
        </Card>
      </main>

      <SiteFooter current={current} className="mx-auto w-full max-w-3xl px-4 pb-8 sm:px-gutter-web" />
    </div>
  );
}
