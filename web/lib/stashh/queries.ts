"use client";

import { useInfiniteQuery, useQuery, type InfiniteData } from "@tanstack/react-query";
import { useSignedInUserId } from "@/lib/auth/session";
import { loadPremiumOffers, subscriptionManagementUrl } from "@/lib/billing/purchases";
import { publicEnv } from "@/lib/env";
import { api } from "./endpoints";
import type { SavedPlace } from "./types";

/** Cache keys — one place, so invalidations can't drift from reads. */
export const keys = {
  places: ["places"] as const,
  lists: ["lists"] as const,
  photos: (placeId: string) => ["photos", placeId] as const,
  me: ["me"] as const,
  billing: ["billing"] as const,
  premiumOffers: (userId: string) => ["premium-offers", userId] as const,
  subscriptionManagement: (userId: string) => ["subscription-management", userId] as const,
};

const HOUR_MS = 60 * 60 * 1000;

/** The reader's whole library, the single source for map, sheet, search and filters. */
export function usePlaces() {
  return useQuery({ queryKey: keys.places, queryFn: api.places.all });
}

export function usePlace(placeId: string | null): SavedPlace | undefined {
  const { data } = usePlaces();
  return placeId ? data?.find((p) => p.id === placeId) : undefined;
}

export function useLists() {
  return useQuery({ queryKey: keys.lists, queryFn: api.lists.all });
}

export function useMe() {
  return useQuery({ queryKey: keys.me, queryFn: api.me, staleTime: Infinity });
}

/** Plan, today's allowance and credits. Analyses run in the DM, so a return to the app refetches it (window focus). */
export function useBilling() {
  return useQuery({ queryKey: keys.billing, queryFn: api.billing.status });
}

/**
 * Premium's prices from RevenueCat, where purchases are on (`NEXT_PUBLIC_REVENUECAT_API_KEY`)
 * and someone is signed in. The packages are the SDK's own objects, kept as they are.
 */
export function usePremiumOffers() {
  const userId = useSignedInUserId();
  return useQuery({
    queryKey: keys.premiumOffers(userId ?? ""),
    queryFn: () => loadPremiumOffers(userId!),
    enabled: Boolean(publicEnv.revenueCatApiKey && userId),
    staleTime: HOUR_MS,
    structuralSharing: false,
  });
}

/** Where someone on a purchased Premium changes or cancels it (Paddle's portal, through RevenueCat). */
export function useSubscriptionManagementUrl(enabled: boolean) {
  const userId = useSignedInUserId();
  return useQuery({
    queryKey: keys.subscriptionManagement(userId ?? ""),
    queryFn: () => subscriptionManagementUrl(userId!),
    enabled: Boolean(enabled && publicEnv.revenueCatApiKey && userId),
  });
}

/**
 * Photos asked for at a time, and the most a place shows (the backend picks up to 8, the venue's own
 * first). A photo's first showing is a billed Google call; after that it comes from Stashh's storage.
 */
const PHOTO_PAGE = 2;
const PHOTO_MAX = 8;

type PhotoPage = { urls: string[]; total: number };

/** Where the next page of photos starts, or undefined when the strip has all it will show. */
function nextPhotoOffset(lastPage: PhotoPage, lastOffset: number): number | undefined {
  const next = lastOffset + PHOTO_PAGE;
  return next < Math.min(lastPage.total, PHOTO_MAX) ? next : undefined;
}

/** The photos so far, and how many the next page will add. */
function photosSoFar(data: InfiniteData<PhotoPage, number>): { urls: string[]; pending: number } {
  // Google may reorder its list between two pages; a photo seen once is shown once.
  const urls = [...new Set(data.pages.flatMap((page) => page.urls))];
  const last = data.pages.at(-1);
  const next = last ? nextPhotoOffset(last, data.pageParams.at(-1) ?? 0) : undefined;
  const pending = last && next !== undefined ? Math.min(PHOTO_PAGE, Math.min(last.total, PHOTO_MAX) - next) : 0;
  return { urls, pending };
}

/**
 * Google photos of a saved place, two at a time: the ones on screen when the place opens, the
 * next two once the strip scrolls to them (`fetchNextPage`), up to eight. Places without a Google
 * id have none to ask for.
 */
export function usePlacePhotos(place: SavedPlace | null, maxWidthPx: number) {
  const placeId = place?.google_place_id ? place.id : null;
  return useInfiniteQuery({
    queryKey: keys.photos(placeId ?? ""),
    queryFn: ({ pageParam }) => api.places.photos(placeId!, { offset: pageParam, limit: PHOTO_PAGE, maxWidthPx }),
    initialPageParam: 0,
    getNextPageParam: (lastPage, _pages, lastOffset) => nextPhotoOffset(lastPage, lastOffset),
    select: photosSoFar,
    enabled: Boolean(placeId),
    staleTime: 24 * 60 * 60 * 1000,
  });
}
