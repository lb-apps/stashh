"use client";

import * as React from "react";
import { UserRound } from "lucide-react";
import { Glyph } from "@/lib/discovery/components/Glyph";
import { IconButton } from "@/lib/discovery/components/IconButton";
import { useCopy } from "@/lib/i18n/provider";
import { shellCopy } from "./copy";
import { useSheetNav } from "./sheet-state";

/** The glyph on the floating button, in px. */
const FAB_GLYPH = 28;

/** Home's one floating button, under the thumb: the reader's profile — their plan, credits and settings. */
export function ProfileFab() {
  const c = useCopy(shellCopy);
  const { open } = useSheetNav();
  return (
    <IconButton
      variant="cobalt"
      size="xl"
      label={c.profile}
      aria-haspopup="dialog"
      onClick={() => open({ name: "profile" })}
      style={{ position: "absolute", right: "var(--sp-7)", bottom: "max(var(--safe-area-bottom, env(safe-area-inset-bottom)), var(--sp-7))", zIndex: 1 }}
    >
      <Glyph icon={UserRound} size={FAB_GLYPH} />
    </IconButton>
  );
}
