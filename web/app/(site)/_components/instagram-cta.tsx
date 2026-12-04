"use client";

import * as React from "react";
import { startAnalytics, track } from "@/lib/analytics/analytics";
// Direct path, not the barrel — see app/(site)/page.tsx.
import { ButtonLink } from "@/lib/discovery/components/Button";

const INSTAGRAM_DM = "https://ig.me/m/stashh.me";

/**
 * The site's one action: a DM to @stashh.me. A client island so each page stays a server
 * component: it starts analytics (the page view) and reports the tap. White on the cobalt
 * landing (`onBrand`), glossy cobalt on bone pages (`primary`); the large CTA radius either way.
 */
export function InstagramCta({
  children,
  surface,
  variant,
  fullWidth = false,
}: {
  children: React.ReactNode;
  surface: "landing" | "pricing";
  variant: "onBrand" | "primary";
  fullWidth?: boolean;
}) {
  React.useEffect(() => startAnalytics(), []);

  return (
    <ButtonLink
      href={INSTAGRAM_DM}
      variant={variant}
      size="lg"
      fullWidth={fullWidth}
      onClick={() => track("instagram_cta_clicked", { surface }, { leavesPage: true })}
    >
      {children}
    </ButtonLink>
  );
}
