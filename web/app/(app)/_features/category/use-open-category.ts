"use client";

import { track } from "@/lib/analytics/analytics";
import type { CategoryEntry } from "@/lib/analytics/events";
import type { CategoryGroup } from "@/lib/stashh/types";
import { useSheetNav } from "../shell/sheet-state";

/** Opens a category's page, counted as a category view from `entry`. */
export function useOpenCategory(entry: CategoryEntry): (category: CategoryGroup, placeCount: number) => void {
  const { open } = useSheetNav();
  return (category, placeCount) => {
    track("category_viewed", { entry, category, place_count: placeCount });
    open({ name: "category", category });
  };
}
