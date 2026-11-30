"use client";

import * as React from "react";
import { AnimatePresence } from "motion/react";
import { track } from "@/lib/analytics/analytics";
import type { PlaceEntry } from "@/lib/analytics/events";
import { FilterChip } from "@/lib/discovery/components/FilterChip";
import { ScopePill } from "@/lib/discovery/components/ScopePill";
import { ScreenBar } from "@/lib/discovery/components/Screen";
import { TEXT_SECONDARY_STRONG } from "@/lib/discovery/pending-tokens";
import { useCopy, useIntlLocale, useT } from "@/lib/i18n/provider";
import { usePosition } from "@/lib/platform/location";
import { formatCount, formatPriceLevel, formatRating } from "@/lib/stashh/format";
import { usePlaces } from "@/lib/stashh/queries";
import { sortNearYou } from "@/lib/stashh/selectors";
import type { CategoryGroup, SavedPlace } from "@/lib/stashh/types";
import { filterCopy } from "../filter/copy";
import { Rail } from "../home/rail";
import type { KnownFact } from "../places/place-meta";
import { placeCopy } from "../places/copy";
import { PlaceGrid, QuietNote, SheetBody } from "../shell/sheet-parts";
import { useSheetNav } from "../shell/sheet-state";
import { categoryCopy } from "./copy";
import { GridFilterSheet } from "./filter-sheet";
import { applyGridFilters, filterOptions, NO_GRID_FILTERS, type FilterParam, type GridFilters } from "./filters";

/** Every saved place of one category, pushed from home's or search's category pills, nearest first. */
export function CategorySheet({ category }: { category: CategoryGroup }) {
  const t = useT();
  const origin = usePosition();
  const places = usePlaces().data;
  const inCategory = React.useMemo(
    () => (places ? sortNearYou(places.filter((p) => p.category_group === category), origin) : null),
    [places, category, origin],
  );
  return <PlaceGridScreen title={t.categories[category]} places={inCategory} entry="category" known="category" />;
}

/**
 * A pushed page of places — a category's, a list's, the newest saves: home's tiles two
 * to a row, in the order given, under how many there are. The title sits in
 * the bar (no large title: the places get the height), and chips docked under
 * it narrow them, one per filter — category, neighbourhood, price, rating,
 * been there — each opening its settings in a bottom sheet whose button
 * applies them; a set chip turns cobalt with the setting on it. Open now just
 * switches on its pill. A chip shows only when it would narrow something. The
 * filters are this page's: they start empty each time it opens.
 */
export function PlaceGridScreen({
  title,
  action,
  description,
  places,
  empty,
  entry,
  known,
}: {
  title: string;
  /** The page's own bar item, across from back (a list's Edit). */
  action?: React.ReactNode;
  /** A line above the places, in the reader's own words (a list's description). */
  description?: string;
  /** In the order the tiles take; null while the library loads. */
  places: SavedPlace[] | null;
  /** What the page says while it has no places; that nothing was found, by default. */
  empty?: string;
  /** Where a tap on a tile is counted from. */
  entry: PlaceEntry;
  /** The fact every tile shares, left out of their subtitles. */
  known?: KnownFact;
}) {
  const t = useT();
  const copy = useCopy(categoryCopy);
  const filter = useCopy(filterCopy);
  const place = useCopy(placeCopy);
  const locale = useIntlLocale();
  const { open } = useSheetNav();
  const [filters, setFilters] = React.useState<GridFilters>(NO_GRID_FILTERS);
  /** The filter whose sheet is open, and the choices made in it so far: they apply only from its button. */
  const [editing, setEditing] = React.useState<{ param: FilterParam; draft: GridFilters } | null>(null);

  const now = new Date();
  const all = places ?? [];
  const options = filterOptions(all, now);
  const tiles = applyGridFilters(all, filters, now);
  const openPlace = (place: SavedPlace) => {
    track("place_viewed", { entry });
    open({ name: "place", placeId: place.id });
  };

  /** A list filter's setting on its chip: the first one, and how many more. */
  const firstOf = (names: string[]) => (names.length ? copy.districts(names[0], names.length - 1) : null);
  /** What a chip says once its filter is set; null while it is off. */
  const setting = (param: FilterParam): string | null => {
    switch (param) {
      case "category":
        return firstOf(filters.categories.map((c) => t.categories[c]));
      case "district":
        return firstOf(filters.districts);
      case "price":
        return filters.prices.length
          ? [...filters.prices]
              .sort((a, b) => a - b)
              .map((level) => formatPriceLevel(level, place.priceMark))
              .join(", ")
          : null;
      case "rating":
        return filters.minRating == null ? null : copy.atLeast(formatRating(filters.minRating, locale));
      case "visit":
        return filters.visit === "all" ? null : filter.visit[filters.visit];
    }
  };
  const chip = (param: FilterParam) => (
    <FilterChip
      key={param}
      size="sm"
      label={copy.params[param]}
      value={setting(param)}
      expanded={editing?.param === param}
      onClick={() => setEditing({ param, draft: filters })}
    />
  );

  const hasChips = options.categories.length || options.districts.length > 1 || options.hours || options.prices.length > 0 || options.rating || options.visit;

  return (
    <>
      <ScreenBar title={title} trailing={action}>
        {hasChips ? (
          <Rail role="group" aria-label={copy.filters} gap="var(--sp-4)" paddingBottom="var(--sp-2)">
            {options.categories.length ? chip("category") : null}
            {options.districts.length > 1 ? chip("district") : null}
            {options.hours ? (
              <ScopePill size="sm" active={filters.openNow} onClick={() => setFilters({ ...filters, openNow: !filters.openNow })}>
                {copy.openNow}
              </ScopePill>
            ) : null}
            {options.prices.length ? chip("price") : null}
            {options.rating ? chip("rating") : null}
            {options.visit ? chip("visit") : null}
          </Rail>
        ) : null}
      </ScreenBar>
      {places == null ? null : (
        <SheetBody gap="var(--sp-6)">
          {description ? (
            <p className="ds-body" style={{ margin: 0, color: TEXT_SECONDARY_STRONG }}>
              {description}
            </p>
          ) : null}
          {!all.length ? (
            <QuietNote>{empty ?? t.errors.notFound}</QuietNote>
          ) : tiles.length ? (
            <>
              <span className="ds-micro" style={{ color: TEXT_SECONDARY_STRONG }}>
                {copy.places(formatCount(tiles.length, locale), tiles.length)}
              </span>
              <PlaceGrid places={tiles} onOpen={openPlace} known={known} />
            </>
          ) : (
            <QuietNote>{copy.noMatch}</QuietNote>
          )}
        </SheetBody>
      )}

      <AnimatePresence>
        {editing ? (
          <GridFilterSheet
            key={editing.param}
            param={editing.param}
            options={options}
            draft={editing.draft}
            onDraft={(draft) => setEditing({ param: editing.param, draft })}
            shown={applyGridFilters(all, editing.draft, now).length}
            onApply={() => {
              setFilters(editing.draft);
              setEditing(null);
            }}
            onClose={() => setEditing(null)}
          />
        ) : null}
      </AnimatePresence>
    </>
  );
}
