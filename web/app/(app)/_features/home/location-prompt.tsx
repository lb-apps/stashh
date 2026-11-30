"use client";

import * as React from "react";
import { LocateFixed } from "lucide-react";
import { track } from "@/lib/analytics/analytics";
import { useCopy } from "@/lib/i18n/provider";
import { useLocation } from "@/lib/platform/location";
import { QuietNote } from "../shell/sheet-parts";
import { homeCopy } from "./copy";
import { DashedTile } from "./home-tiles";

/**
 * "Near you" without a position: one tile that asks for it, drawn as "Create a
 * list" is — something the section is waiting for. The browser's
 * own prompt follows the tap, so there is no priming dialog in front of it.
 * Denied (or timed out in an in-app browser): one line on how to turn it on.
 */
export function LocationPrompt() {
  const copy = useCopy(homeCopy);
  const { state, locate } = useLocation();

  if (state.status === "granted") return null;
  if (state.status === "denied") return <QuietNote>{copy.locationOff}</QuietNote>;

  const locating = state.status === "locating";
  const turnOn = async () => {
    const position = await locate();
    track("location_permission_answered", { is_granted: position !== null, surface: "home_prompt" });
  };
  return <DashedTile icon={LocateFixed} label={locating ? copy.locating : copy.useLocation} disabled={locating} onClick={() => void turnOn()} />;
}
