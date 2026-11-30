import { isOpenNow, type VisitFilter } from "@/lib/stashh/selectors";
import type { CategoryGroup, SavedPlace } from "@/lib/stashh/types";

/** What a page of places (a category's, the newest saves) can narrow them by. Empty lists and nulls are "any". */
export interface GridFilters {
  categories: CategoryGroup[];
  districts: string[];
  openNow: boolean;
  prices: number[];
  minRating: number | null;
  visit: VisitFilter;
}

export const NO_GRID_FILTERS: GridFilters = { categories: [], districts: [], openNow: false, prices: [], minRating: null, visit: "all" };

/** The filters that open a sheet; open now switches on its pill. */
export type FilterParam = "category" | "district" | "price" | "rating" | "visit";

/** The rating floors on offer. */
export const RATING_FLOORS = [4, 4.5] as const;

export function applyGridFilters(places: SavedPlace[], f: GridFilters, now: Date): SavedPlace[] {
  return places.filter(
    (p) =>
      (!f.categories.length || f.categories.includes(p.category_group)) &&
      (!f.districts.length || (p.district != null && f.districts.includes(p.district))) &&
      (!f.openNow || isOpenNow(p, now) === true) &&
      (!f.prices.length || (p.price_level != null && f.prices.includes(p.price_level))) &&
      (f.minRating == null || (p.rating != null && p.rating >= f.minRating)) &&
      (f.visit === "all" || (f.visit === "been") === (p.visited_at != null)),
  );
}

/** The parameter is set to something. */
export function isSet(f: GridFilters, param: FilterParam): boolean {
  switch (param) {
    case "category":
      return f.categories.length > 0;
    case "district":
      return f.districts.length > 0;
    case "price":
      return f.prices.length > 0;
    case "rating":
      return f.minRating != null;
    case "visit":
      return f.visit !== "all";
  }
}

/** The parameter back to "any". */
export function cleared(f: GridFilters, param: FilterParam): GridFilters {
  switch (param) {
    case "category":
      return { ...f, categories: [] };
    case "district":
      return { ...f, districts: [] };
    case "price":
      return { ...f, prices: [] };
    case "rating":
      return { ...f, minRating: null };
    case "visit":
      return { ...f, visit: "all" };
  }
}

/** `value` added to the list, or taken out if it is in it. */
export function toggled<T>(list: T[], value: T): T[] {
  return list.includes(value) ? list.filter((v) => v !== value) : [...list, value];
}

/**
 * What the page's places offer to filter by: a filter shows only when some
 * setting of it would narrow them — places of more than one category, in more than one neighbourhood,
 * opening hours known, more than one price (or a price beside none), a rating
 * floor that some pass and some miss, places both been to and not.
 */
export function filterOptions(places: SavedPlace[], now: Date) {
  const categories = new Map<CategoryGroup, number>();
  for (const p of places) categories.set(p.category_group, (categories.get(p.category_group) ?? 0) + 1);
  const districts = new Map<string, number>();
  for (const p of places) if (p.district) districts.set(p.district, (districts.get(p.district) ?? 0) + 1);
  const priceLevels = new Set(places.map((p) => p.price_level));
  const narrows = (count: number) => count > 0 && count < places.length;
  return {
    /** Largest first; none while every place is of one. */
    categories: categories.size > 1 ? [...categories.entries()].sort((a, b) => b[1] - a[1]).map(([category]) => category) : [],
    /** Largest first. */
    districts: [...districts.entries()].sort((a, b) => b[1] - a[1]).map(([name]) => name),
    hours: places.some((p) => isOpenNow(p, now) != null),
    /** Cheapest first. */
    prices: priceLevels.size > 1 ? [...priceLevels].filter((l): l is number => l != null).sort((a, b) => a - b) : [],
    rating: RATING_FLOORS.some((floor) => narrows(places.filter((p) => p.rating != null && p.rating >= floor).length)),
    visit: narrows(places.filter((p) => p.visited_at != null).length),
  };
}

export type FilterOptions = ReturnType<typeof filterOptions>;
