import Link from "next/link";

/** The wordmark home, at the top of every utility-mode page on the site. */
export function SiteHeader() {
  return (
    <header className="mx-auto flex w-full max-w-3xl px-4 pt-6 sm:px-gutter-web sm:pt-10">
      <Link className="ds-title-2 inline-flex min-h-11 items-center text-cobalt-500" href="/">
        Stashh
      </Link>
    </header>
  );
}
