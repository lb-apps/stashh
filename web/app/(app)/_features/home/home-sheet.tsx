"use client";

import * as React from "react";
import { Plus, SlidersHorizontal } from "lucide-react";
import { track } from "@/lib/analytics/analytics";
import { ActionPill } from "@/lib/discovery/components/ActionPill";
import { ScreenHeader, useScreenScroll } from "@/lib/discovery/components/Screen";
import { SearchField } from "@/lib/discovery/components/SearchField";
import { useCopy, useIntlLocale } from "@/lib/i18n/provider";
import { usePosition } from "@/lib/platform/location";
import { formatCount } from "@/lib/stashh/format";
import { useLists, usePlaces } from "@/lib/stashh/queries";
import { countBy, isFiltered, neighbourhoods, newestFirst, sortNearYou } from "@/lib/stashh/selectors";
import type { CategoryGroup, ListSummary, SavedPlace } from "@/lib/stashh/types";
import { useOpenArea } from "../area/use-open-area";
import { useOpenCategory } from "../category/use-open-category";
import { EmptyLibrary } from "../library/empty-library";
import { ContentSection, PlaceGrid, QuietNote, SheetBody } from "../shell/sheet-parts";
import { useSheetNav } from "../shell/sheet-state";
import { useVisiblePlaces } from "../shell/use-visible-places";
import { homeCopy } from "./copy";
import { AreaRail, PlaceCardRail, TypeRows } from "./home-rails";
import { CircleButton, DashedTile } from "./home-tiles";
import { MoreListsRow, SavedListRow, useOpenList } from "./list-stack-row";
import { LocationPrompt } from "./location-prompt";
import { SearchResults } from "./search-results";

/** The newest saves on home, two to a row; the header and "See all" open them all, filterable. */
const SAVED_LIMIT = 6;
/** How many cards Near you carries; the map shows them all. */
const NEAR_LIMIT = 8;
/** Lists drawn as stacks; "+N more lists" opens the rest in My places. */
const LIST_LIMIT = 3;
/** Neighbourhoods on their rail, the most saved first; the section header opens the rest. */
const AREA_LIMIT = 5;

/**
 * The home screen. Its top is a search across everything with the filter
 * inside it, pinned while the page scrolls (the profile is the floating button). Under it, one
 * page of sections: newest saves, near you, your lists, types and
 * neighbourhoods. Typing replaces the sections with results grouped by kind.
 * Nothing saved yet: the paste invitation.
 */
export function HomeSheet() {
  const copy = useCopy(homeCopy);
  const places = usePlaces().data;
  const { state, open } = useSheetNav();
  const scrollToTop = useScreenScroll();
  const [query, setQuery] = React.useState("");

  if (places?.length === 0) {
    return (
      <>
        <ScreenHeader>{null}</ScreenHeader>
        <EmptyLibrary />
      </>
    );
  }

  const filtered = isFiltered(state.filters);
  // A type, an area or a city picked in the results narrows the search from the top.
  const onSearch = (next: string) => {
    setQuery(next);
    scrollToTop();
  };

  return (
    <>
      <ScreenHeader>
        {/* Room above the field for its focus outline: the scroll area clips what reaches past its top. */}
        <div role="search" style={{ padding: "var(--sp-2) 0 var(--sp-4)" }}>
          <SearchField
            variant="filledOnWhite"
            size="md"
            value={query}
            placeholder={copy.searchPlaceholder}
            aria-label={copy.search}
            enterKeyHint="search"
            autoCapitalize="none"
            autoCorrect="off"
            spellCheck={false}
            clearLabel={copy.clearSearch}
            onChange={(event) => setQuery(event.target.value)}
            onClear={() => setQuery("")}
            trailing={<CircleButton plain icon={SlidersHorizontal} label={filtered ? copy.filterActive : copy.filter} dot={filtered} onClick={() => open({ name: "filter" })} />}
          />
        </div>
      </ScreenHeader>
      {places == null ? null : query.trim() ? <SearchResults all={places} query={query} onSearch={onSearch} /> : <Sections all={places} />}
    </>
  );
}

/** Newest saves, near you, your lists, types and neighbourhoods; a type and a neighbourhood each open their page. */
function Sections({ all }: { all: SavedPlace[] }) {
  const copy = useCopy(homeCopy);
  const locale = useIntlLocale();
  const { open } = useSheetNav();
  const openArea = useOpenArea("home");
  const openCategory = useOpenCategory("home");
  const { places: visible } = useVisiblePlaces();
  const lists = useLists().data;

  const saved = React.useMemo(() => newestFirst(visible).slice(0, SAVED_LIMIT), [visible]);
  const categories = React.useMemo(() => countBy<CategoryGroup>(all, (p) => p.category_group), [all]);
  const areas = React.useMemo(() => neighbourhoods(all), [all]);

  const n = (count: number) => formatCount(count, locale);
  const openPlace = (place: SavedPlace) => {
    track("place_viewed", { entry: "home" });
    open({ name: "place", placeId: place.id });
  };
  const openRecent = () => open({ name: "recent" });
  const openAreas = () => open({ name: "areas" });

  return (
    <SheetBody gap="var(--sp-11)">
      {saved.length ? (
        <ContentSection title={copy.savedSpots} meta={copy.spots(n(visible.length), visible.length)} onMore={openRecent}>
          <PlaceGrid places={saved} onOpen={openPlace} />
          <ActionPill tone="cobalt" onClick={openRecent} style={{ width: "100%", justifyContent: "center" }}>
            {copy.seeAll}
          </ActionPill>
        </ContentSection>
      ) : null}

      <NearYou visible={visible} onOpen={openPlace} />

      {/* Shown once the lists have loaded, with or without any: it is where a first list starts. */}
      {lists ? <YourLists all={all} lists={lists} /> : null}

      <ContentSection title={copy.types}>
        <TypeRows types={categories} onPick={openCategory} />
      </ContentSection>

      {areas.length ? (
        <ContentSection title={copy.neighbourhoods} meta={copy.areas(n(areas.length), areas.length)} onMore={openAreas}>
          <AreaRail
            areas={areas.slice(0, AREA_LIMIT)}
            onOpen={(area) => openArea(area.name, area.count)}
            more={areas.length > AREA_LIMIT ? { label: copy.allAreas, onClick: openAreas } : undefined}
          />
        </ContentSection>
      ) : null}
    </SheetBody>
  );
}

/**
 * Near you: the nearest places as cards, then "Show on map" across the
 * section (once there is a place to show), which pushes them all onto the map — as the header does, with how
 * many there are. Without a position, the tile
 * that asks for it — nearest first would otherwise only repeat the newest saves.
 */
function NearYou({ visible, onOpen }: { visible: SavedPlace[]; onOpen: (place: SavedPlace) => void }) {
  const copy = useCopy(homeCopy);
  const locale = useIntlLocale();
  const origin = usePosition();
  const { open } = useSheetNav();
  const nearest = React.useMemo(() => (origin ? sortNearYou(visible, origin).slice(0, NEAR_LIMIT) : []), [visible, origin]);
  const showOnMap = () => {
    track("nearby_map_opened", { place_count: visible.length, has_location: origin != null });
    open({ name: "nearby" });
  };

  return (
    <ContentSection title={copy.nearYou} meta={copy.spots(formatCount(visible.length, locale), visible.length)} onMore={showOnMap}>
      {!origin ? <LocationPrompt /> : nearest.length ? <PlaceCardRail places={nearest} onOpen={onOpen} /> : <QuietNote>{copy.nothingMatches}</QuietNote>}
      {/* With no place near to show, there is nothing yet to see on the map. */}
      {nearest.length ? (
        <ActionPill tone="cobalt" onClick={showOnMap} style={{ width: "100%", justifyContent: "center" }}>
          {copy.showOnMap}
        </ActionPill>
      ) : null}
    </ContentSection>
  );
}

/**
 * Your lists, as the design draws them: up to three as stacks, "+N more lists"
 * past them, then the tile that starts a new one — on its own while there are
 * none. The header and "+N more lists" open them all in My places.
 */
function YourLists({ all, lists }: { all: SavedPlace[]; lists: ListSummary[] }) {
  const copy = useCopy(homeCopy);
  const locale = useIntlLocale();
  const { open } = useSheetNav();
  const openList = useOpenList();
  const n = (count: number) => formatCount(count, locale);
  const openLibrary = () => open({ name: "library" });
  const more = lists.length - LIST_LIMIT;

  return (
    <ContentSection
      title={copy.yourLists}
      meta={lists.length ? copy.lists(n(lists.length), lists.length) : undefined}
      onMore={lists.length ? openLibrary : undefined}
    >
      <div style={{ display: "flex", flexDirection: "column", gap: "var(--sp-7)" }}>
        {lists.slice(0, LIST_LIMIT).map((list) => (
          <SavedListRow key={list.id} list={list} all={all} onOpen={openList} />
        ))}
        {more > 0 ? <MoreListsRow count={`+${n(more)}`} label={copy.moreLists(n(more), more)} onOpen={openLibrary} /> : null}
        <DashedTile icon={Plus} label={copy.createList} onClick={() => open({ name: "newlist", target: { kind: "empty" } })} />
      </div>
    </ContentSection>
  );
}
