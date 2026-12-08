"use client";

import * as React from "react";
import { AnimatePresence } from "motion/react";
import { NavigationStack } from "@/lib/discovery/components/NavigationStack";
import { PageSheet, PresentingLayer } from "@/lib/discovery/components/PageSheet";
import { Screen } from "@/lib/discovery/components/Screen";
import { useCopy, useT } from "@/lib/i18n/provider";
import { AreaSheet } from "../area/area-sheet";
import { AreasSheet } from "../area/areas-sheet";
import { CategorySheet } from "../category/category-sheet";
import { FilterSheet } from "../filter/filter-sheet";
import { HomeSheet } from "../home/home-sheet";
import { LibrarySheet } from "../library/library-sheet";
import { ListDetailSheet } from "../lists/list-detail-sheet";
import { PlaceSheet } from "../place/place-sheet";
import { PremiumSheet, usePremiumSheetTone } from "../premium/premium-sheet";
import { ProfileSheet } from "../profile/profile-sheet";
import { ListPickerSheet } from "../recognize/list-picker-sheet";
import { EditListSheet } from "../lists/edit-list-sheet";
import { NearbySheet } from "../nearby/nearby-sheet";
import { NewListSheet } from "../recognize/new-list-sheet";
import { RecentSheet } from "../recent/recent-sheet";
import { shellCopy } from "./copy";
import type { EntrySheet } from "./entry";
import { ProfileFab } from "./profile-fab";
import { RewardToast } from "./reward-toast";
import { PresentedAt, reduceSheet, SheetNavProvider, sheetStateFor, useSheetNav, type PushRoute, type SheetRoute } from "./sheet-state";

/** One screen per pushed route; every screen is composed from the shared parts. */
function PushScreen({ route }: { route: PushRoute }) {
  switch (route.name) {
    case "library":
      return <LibrarySheet />;
    case "listdetail":
      return <ListDetailSheet listId={route.listId} />;
    case "areas":
      return <AreasSheet />;
    case "area":
      return <AreaSheet district={route.district} />;
    case "nearby":
      return <NearbySheet />;
    case "recent":
      return <RecentSheet />;
    case "category":
      return <CategorySheet category={route.category} />;
  }
}

/** One screen per presented route. */
function SheetScreen({ route }: { route: SheetRoute }) {
  switch (route.name) {
    case "listpicker":
      return <ListPickerSheet target={route.target} />;
    case "newlist":
      return <NewListSheet target={route.target} />;
    case "editlist":
      return <EditListSheet listId={route.listId} />;
    case "place":
      return <PlaceSheet placeId={route.placeId} />;
    case "filter":
      return <FilterSheet />;
    case "profile":
      return <ProfileSheet />;
    case "premium":
      return <PremiumSheet source={route.source} />;
  }
}

/**
 * The app, navigated as iOS does. Home is the root of a navigation stack: a
 * step down — My places, a list, a neighbourhood — is pushed on from the right,
 * and back (the button or a swipe from the left edge) pops it. A task — a place,
 * the filter, the profile — is presented over the whole stack as a page sheet,
 * a list picker over the place; closing it uncovers what was under it, which
 * kept its scroll. The + button on home asks what to create. `entry` is a sheet
 * a link asked for (`/app?sheet=premium`), already presented when the app opens.
 */
export function MapApp({ entry }: { entry: EntrySheet | null }) {
  const [state, dispatch] = React.useReducer(reduceSheet, entry, sheetStateFor);

  // The screen is up; the address drops its `?sheet=`, so a reload opens home rather than the screen again.
  React.useEffect(() => {
    if (entry) window.history.replaceState(null, "", "/app");
  }, [entry]);

  return (
    <SheetNavProvider state={state} dispatch={dispatch}>
      <AppScreens />
    </SheetNavProvider>
  );
}

function AppScreens() {
  const t = useT();
  const c = useCopy(shellCopy);
  const nav = useSheetNav();
  const { path, stack } = nav.state;
  const premiumTone = usePremiumSheetTone();

  return (
    <div style={{ position: "absolute", inset: 0, overflow: "hidden", background: "var(--ink)" }}>
      <PresentingLayer covered={stack.length > 0}>
        <NavigationStack
          root={
            <>
              <Screen aria-label="Stashh">
                <HomeSheet />
              </Screen>
              <ProfileFab />
            </>
          }
          screens={path.map(({ id, route }) => ({ key: id, label: "Stashh", content: <PushScreen route={route} /> }))}
          onPop={nav.pop}
          backLabel={t.common.back}
        />
      </PresentingLayer>

      <AnimatePresence>
        {stack.map(({ id, route }, depth) => (
          <PageSheet
            key={id}
            covered={depth < stack.length - 1}
            onClose={() => nav.close(depth)}
            closeLabel={t.common.close}
            aria-label={route.name === "profile" ? c.profile : route.name === "premium" ? c.premium : "Stashh"}
            tone={route.name === "premium" ? premiumTone : "utility"}
          >
            <PresentedAt depth={depth}>
              <SheetScreen route={route} />
            </PresentedAt>
          </PageSheet>
        ))}
      </AnimatePresence>

      <RewardToast />
    </div>
  );
}
