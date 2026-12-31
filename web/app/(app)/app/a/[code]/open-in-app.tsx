"use client";

import * as React from "react";
import { BrandMoment } from "@/lib/discovery/components/BrandMoment";
import { Button, ButtonLink } from "@/lib/discovery/components/Button";
import { GlossyObject } from "@/lib/discovery/components/GlossyObject";
import { useT } from "@/lib/i18n/provider";
import { iosAppSignInUrl, rememberIosApp } from "@/lib/platform/ios-app";
import { SignedOut } from "../../../_components/signed-out";
import type { EntrySheet } from "../../../_features/shell/entry";
import { signInTokenForApp } from "./actions";
import { RedeemLink } from "./redeem-link";

type Handoff = { step: "preparing" } | { step: "ready"; url: string } | { step: "invalid" } | { step: "web" };

/**
 * Hands a DM link to the iOS app, signed in, as soon as the page is up. The buttons are for whoever
 * is still here: the app was not opened, or they came back from it.
 */
export function OpenInApp({ code, next }: { code: string; next: EntrySheet | null }) {
  const t = useT();
  const [handoff, setHandoff] = React.useState<Handoff>({ step: "preparing" });
  const started = React.useRef(false);

  React.useEffect(() => {
    // Strict Mode runs effects twice in development; one try is enough.
    if (started.current) return;
    started.current = true;
    (async () => {
      const url = await appUrl(code, next);
      setHandoff(url ? { step: "ready", url } : { step: "invalid" });
      if (url) window.location.href = url;
    })();
  }, [code, next]);

  const isReady = handoff.step === "ready";
  React.useEffect(() => {
    if (!isReady) return;
    const onVisibilityChange = async () => {
      if (document.hidden) {
        rememberIosApp(true);
        return;
      }
      // Back from the app: its token is spent, the button needs a new one.
      const url = await appUrl(code, next);
      if (url) setHandoff({ step: "ready", url });
    };
    document.addEventListener("visibilitychange", onVisibilityChange);
    return () => document.removeEventListener("visibilitychange", onVisibilityChange);
  }, [isReady, code, next]);

  if (handoff.step === "web") return <RedeemLink code={code} next={next} />;
  if (handoff.step === "invalid") return <SignedOut variant="invalid" />;

  const continueOnWeb = () => {
    rememberIosApp(false);
    setHandoff({ step: "web" });
  };

  return (
    <BrandMoment
      object={<GlossyObject tint="cobalt" size={160} />}
      headline={t.auth.openingApp}
      action={
        isReady ? (
          <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 8 }}>
            <ButtonLink href={handoff.url} variant="onBrand" size="lg">
              {t.auth.openInApp}
            </ButtonLink>
            <Button variant="ghost" onClick={continueOnWeb} style={{ color: "var(--white)" }}>
              {t.auth.continueOnWeb}
            </Button>
          </div>
        ) : null
      }
      style={{ height: "100%" }}
    />
  );
}

async function appUrl(code: string, next: EntrySheet | null): Promise<string | null> {
  const tokenHash = await signInTokenForApp(code);
  return tokenHash && iosAppSignInUrl(tokenHash, next);
}
