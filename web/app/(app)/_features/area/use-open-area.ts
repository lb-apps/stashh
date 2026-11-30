"use client";

import { track } from "@/lib/analytics/analytics";
import type { AreaEntry } from "@/lib/analytics/events";
import { useSheetNav } from "../shell/sheet-state";

/** Opens a neighbourhood's page, counted as an area view from `entry`. */
export function useOpenArea(entry: AreaEntry): (district: string, placeCount: number) => void {
  const { open } = useSheetNav();
  return (district, placeCount) => {
    track("area_viewed", { entry, place_count: placeCount });
    open({ name: "area", district });
  };
}
