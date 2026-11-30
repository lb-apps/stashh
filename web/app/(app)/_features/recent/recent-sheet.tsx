"use client";

import * as React from "react";
import { useCopy } from "@/lib/i18n/provider";
import { usePlaces } from "@/lib/stashh/queries";
import { newestFirst } from "@/lib/stashh/selectors";
import { PlaceGridScreen } from "../category/category-sheet";
import { homeCopy } from "../home/copy";

/** Every saved place, newest first, pushed from home's newest saves: a category's page for all of them. */
export function RecentSheet() {
  const copy = useCopy(homeCopy);
  const places = usePlaces().data;
  const newest = React.useMemo(() => (places ? newestFirst(places) : null), [places]);
  return <PlaceGridScreen title={copy.savedSpots} places={newest} entry="recent" />;
}
