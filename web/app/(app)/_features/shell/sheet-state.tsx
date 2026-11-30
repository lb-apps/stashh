"use client";

import * as React from "react";
import type { PaywallSource } from "@/lib/analytics/events";
import { NO_FILTERS, type PlaceFilters } from "@/lib/stashh/selectors";
import type { CategoryGroup } from "@/lib/stashh/types";
import type { EntrySheet } from "./entry";

/** What a list picker / new list files: one saved place, or nothing yet. */
export type ListTarget = { kind: "place"; placeId: string } | { kind: "empty" };

/** A step down the hierarchy, pushed onto the page's navigation stack: it slides in from the right. */
export type PushRoute =
  | { name: "library" }
  | { name: "listdetail"; listId: string }
  | { name: "areas" }
  | { name: "area"; district: string }
  | { name: "nearby" }
  | { name: "recent" }
  | { name: "category"; category: CategoryGroup };

/** A task of its own, presented over the current screen as an iOS sheet. */
export type SheetRoute =
  | { name: "listpicker"; target: ListTarget }
  | { name: "newlist"; target: ListTarget }
  | { name: "editlist"; listId: string }
  | { name: "place"; placeId: string }
  | { name: "filter" }
  | { name: "profile" }
  | { name: "premium"; source: PaywallSource };

/** Any screen the app can show over home. Its kind decides how it arrives — as SwiftUI's destination vs `.sheet`. */
export type Route = PushRoute | SheetRoute;

const PUSHED: ReadonlySet<Route["name"]> = new Set<PushRoute["name"]>(["library", "listdetail", "areas", "area", "nearby", "recent", "category"]);

export function isPushRoute(route: Route): route is PushRoute {
  return PUSHED.has(route.name);
}

/** One screen on the stack or one sheet. The id tells it apart from a screen shown later at the same depth. */
export interface Shown<R extends Route> {
  id: number;
  route: R;
}
export type Pushed = Shown<PushRoute>;
export type Presented = Shown<SheetRoute>;

/**
 * Which screens are up. Home is the root of a navigation stack: a step down
 * pushes a screen onto `path`, and back pops it. A task is presented over
 * everything as a sheet, onto `stack`, and closing it uncovers what was under it.
 * One reducer for the whole app, so every transition is a named action that
 * reads straight off `reduceSheet`.
 */
export interface SheetState {
  /** Screens pushed onto home, bottom to top. */
  path: Pushed[];
  /** Sheets presented over the page, bottom to top. */
  stack: Presented[];
  nextId: number;
  /** Narrow the places home shows (Filter screen). */
  filters: PlaceFilters;
}

export type SheetAction =
  | { type: "push"; route: PushRoute }
  /** Pops the screen at `depth` of `path` and everything pushed over it. */
  | { type: "pop"; depth: number }
  | { type: "present"; route: SheetRoute }
  /** Closes the sheet at `depth` and everything presented over it. */
  | { type: "close"; depth: number }
  | { type: "filters"; filters: PlaceFilters };

export const initialSheetState: SheetState = { path: [], stack: [], nextId: 0, filters: NO_FILTERS };

/** Home, with the screen a link asked for already presented over it. */
export function sheetStateFor(entry: EntrySheet | null): SheetState {
  return entry === "premium" ? reduceSheet(initialSheetState, { type: "present", route: { name: "premium", source: "dm" } }) : initialSheetState;
}

const sameRoute = (a: Route | undefined, b: Route) => JSON.stringify(a) === JSON.stringify(b);

export function reduceSheet(state: SheetState, action: SheetAction): SheetState {
  switch (action.type) {
    case "push":
      // A second tap on what is already on top pushes nothing new.
      if (!state.stack.length && sameRoute(state.path.at(-1)?.route, action.route)) return state;
      // Pushes belong to the page. Asked for from a sheet, the sheets go first, so the push is never hidden under one.
      return { ...state, stack: [], path: [...state.path, { id: state.nextId, route: action.route }], nextId: state.nextId + 1 };
    case "pop":
      return { ...state, path: state.path.slice(0, Math.max(0, action.depth)) };
    case "present":
      // A second tap on what is already on top presents nothing new.
      if (sameRoute(state.stack.at(-1)?.route, action.route)) return state;
      return { ...state, stack: [...state.stack, { id: state.nextId, route: action.route }], nextId: state.nextId + 1 };
    case "close":
      return { ...state, stack: state.stack.slice(0, Math.max(0, action.depth)) };
    case "filters":
      return { ...state, filters: action.filters };
  }
}

interface SheetNav {
  state: SheetState;
  /** Shows a screen: pushes a step down the hierarchy, presents a task as a sheet. */
  open: (route: Route) => void;
  /** Pops the pushed screen at `depth` and everything over it. */
  pop: (depth: number) => void;
  /** Closes the sheet at `depth` and everything presented over it. */
  close: (depth: number) => void;
  setFilters: (filters: PlaceFilters) => void;
}

const SheetNavContext = React.createContext<SheetNav | null>(null);
const DepthContext = React.createContext<number | null>(null);

/** Screens navigate through this — never by holding the reducer themselves. */
export function SheetNavProvider({ state, dispatch, children }: { state: SheetState; dispatch: React.Dispatch<SheetAction>; children: React.ReactNode }) {
  const nav = React.useMemo<SheetNav>(
    () => ({
      state,
      open: (route) => dispatch(isPushRoute(route) ? { type: "push", route } : { type: "present", route }),
      pop: (depth) => dispatch({ type: "pop", depth }),
      close: (depth) => dispatch({ type: "close", depth }),
      setFilters: (filters) => dispatch({ type: "filters", filters }),
    }),
    [state, dispatch],
  );
  return <SheetNavContext value={nav}>{children}</SheetNavContext>;
}

export function useSheetNav(): SheetNav {
  const nav = React.use(SheetNavContext);
  if (!nav) throw new Error("useSheetNav() must be used inside <SheetNavProvider>");
  return nav;
}

/** Tells a sheet where it stands among the sheets, so it can close itself. */
export function PresentedAt({ depth, children }: { depth: number; children: React.ReactNode }) {
  return <DepthContext value={depth}>{children}</DepthContext>;
}

/**
 * Closes the screen it is called from, uncovering the one under it. With
 * `alsoBelow`, that many of the screens it was presented over close too — a new
 * list made from the list picker closes the picker with it.
 */
export function useCloseScreen(): (alsoBelow?: number) => void {
  const depth = React.use(DepthContext);
  const { close } = useSheetNav();
  if (depth == null) throw new Error("useCloseScreen() must be used inside a presented screen");
  return React.useCallback((alsoBelow = 0) => close(depth - alsoBelow), [close, depth]);
}
