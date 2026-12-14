import { createHash } from "node:crypto";
import type { SupabaseClient } from "@supabase/supabase-js";
import { inferExtension } from "../../lib/thumbnailUploader.js";
import type { Logger } from "../../lib/logger.js";
import type { IGooglePlacesClient } from "../../services/google/google-places-client.js";
import type { IGooglePhotoMediaClient } from "../../services/google/google-photo-media-client.js";
import type { GooglePhotoV1 } from "../../services/google/types.js";
import type { Database } from "../../types/database.js";
import type { PlacePhotoRow, PlacesRepository } from "./repository.js";

/** A photo whose longer side is under this looks soft on a phone; it goes after the others. */
const SHARP_LONG_SIDE_PX = 800;

/** The width Stashh keeps a photo at: what the web's photo strip asks for. */
export const STORED_PHOTO_WIDTH_PX = 800;

/** One of a place's photos as Stashh shows it, with what it takes to credit and keep it. */
export interface PickedPhoto {
  /** Google's name for the photo in this answer only: it expires. */
  name: string;
  /** Names the same photo in every answer (`photoFingerprint`). */
  fingerprint: string;
  width: number | null;
  height: number | null;
  authorName: string | null;
  authorUri: string | null;
  /** The author carries the place's name: the venue posted it. */
  fromVenue: boolean;
  googleMapsUri: string | null;
}

/** Lower case without accents, punctuation or extra spaces; dotless ı reads as i. */
function simplifyName(text: string): string {
  return text
    .normalize("NFKD")
    .replace(/\p{M}/gu, "")
    .toLowerCase()
    .replace(/ı/g, "i")
    .replace(/[^\p{L}\p{N}]+/gu, " ")
    .trim();
}

/**
 * Whether a photo's author is the venue itself. Google marks no photo as the owner's, but a venue's
 * own photos carry its name as their author: the same name, or one name followed by more words
 * ("Tersane" for "Tersane İstanbul"), compared without case, accents or punctuation. The shorter
 * name needs 4 letters or digits, so a short first name never matches.
 */
export function isVenueAuthor(authorName: string | null | undefined, placeName: string): boolean {
  if (!authorName) return false;
  const author = simplifyName(authorName);
  const place = simplifyName(placeName);
  const authorLetters = author.replace(/ /g, "");
  const placeLetters = place.replace(/ /g, "");
  if (Math.min(authorLetters.length, placeLetters.length) < 4) return false;
  return authorLetters === placeLetters || author.startsWith(`${place} `) || place.startsWith(`${author} `);
}

/**
 * Names a photo across answers. Google's photo name expires and changes from one answer to the next;
 * the photo's Google Maps link stays the same. Without a link, its author's link and size.
 */
export function photoFingerprint(photo: GooglePhotoV1): string {
  const author = photo.authorAttributions?.[0];
  const key = photo.googleMapsUri
    ? `maps:${photo.googleMapsUri}`
    : `author:${author?.uri ?? ""}|${photo.widthPx ?? 0}x${photo.heightPx ?? 0}`;
  return createHash("sha1").update(key).digest("hex").slice(0, 20);
}

function isSoft(photo: PickedPhoto): boolean {
  return photo.width !== null && photo.height !== null && Math.max(photo.width, photo.height) < SHARP_LONG_SIDE_PX;
}

/**
 * The photos a place shows, at most `max`: the venue's own first, then the others, each group in
 * Google's order; a photo whose longer side is under 800 px goes last.
 */
export function pickPlacePhotos(photos: GooglePhotoV1[], placeName: string, max: number): PickedPhoto[] {
  const seen = new Set<string>();
  const candidates: PickedPhoto[] = [];
  for (const photo of photos) {
    if (!photo.name) continue;
    const fingerprint = photoFingerprint(photo);
    if (seen.has(fingerprint)) continue;
    seen.add(fingerprint);
    const author = photo.authorAttributions?.[0];
    candidates.push({
      name: photo.name,
      fingerprint,
      width: photo.widthPx ?? null,
      height: photo.heightPx ?? null,
      authorName: author?.displayName ?? null,
      authorUri: author?.uri ?? null,
      fromVenue: isVenueAuthor(author?.displayName, placeName),
      googleMapsUri: photo.googleMapsUri ?? null,
    });
  }
  const rank = (photo: PickedPhoto) => (isSoft(photo) ? 2 : 0) + (photo.fromVenue ? 0 : 1);
  return candidates
    .map((photo, order) => ({ photo, order }))
    .sort((a, b) => rank(a.photo) - rank(b.photo) || a.order - b.order)
    .slice(0, max)
    .map(({ photo }) => photo);
}

/** Where kept photos live: a row each in `place_photos`, a file each in the `place-photos` bucket. */
export interface PlacePhotoStore {
  /** The place's kept photos, in the order shown. */
  list(placeId: string): Promise<PlacePhotoRow[]>;
  /** The kept photos of several places, each place's in the order shown. */
  listOf(placeIds: string[]): Promise<PlacePhotoRow[]>;
  url(row: PlacePhotoRow): string;
  /** Downloads the photo from `sourceUri` and keeps it at `position`. */
  save(placeId: string, photo: PickedPhoto, position: number, sourceUri: string): Promise<void>;
  reposition(placeId: string, fingerprint: string, position: number): Promise<void>;
  /** Deletes the rows, then their files. */
  remove(placeId: string, rows: PlacePhotoRow[]): Promise<void>;
}

export class SupabasePlacePhotoStore implements PlacePhotoStore {
  constructor(
    private readonly repo: PlacesRepository,
    private readonly supabase: SupabaseClient<Database>,
    private readonly bucket: string,
    private readonly log: Logger,
  ) {}

  list(placeId: string): Promise<PlacePhotoRow[]> {
    return this.repo.listPlacePhotos(placeId);
  }

  listOf(placeIds: string[]): Promise<PlacePhotoRow[]> {
    return this.repo.listPlacePhotosOf(placeIds);
  }

  url(row: PlacePhotoRow): string {
    return this.supabase.storage.from(this.bucket).getPublicUrl(row.storage_path).data.publicUrl;
  }

  async save(placeId: string, photo: PickedPhoto, position: number, sourceUri: string): Promise<void> {
    const response = await fetch(sourceUri);
    if (!response.ok) throw new Error(`photo download answered ${response.status}`);
    const contentType = response.headers.get("content-type") ?? "image/jpeg";
    const path = `${placeId}/${photo.fingerprint}.${inferExtension(contentType)}`;
    const upload = await this.supabase.storage
      .from(this.bucket)
      .upload(path, new Uint8Array(await response.arrayBuffer()), { contentType, upsert: true, cacheControl: "2592000" });
    if (upload.error) throw upload.error;
    await this.repo.upsertPlacePhoto({
      place_id: placeId,
      fingerprint: photo.fingerprint,
      position,
      storage_path: path,
      width: photo.width,
      height: photo.height,
      author_name: photo.authorName,
      author_uri: photo.authorUri,
      from_venue: photo.fromVenue,
      google_maps_uri: photo.googleMapsUri,
      stored_at: new Date().toISOString(),
    });
  }

  reposition(placeId: string, fingerprint: string, position: number): Promise<void> {
    return this.repo.setPlacePhotoPosition(placeId, fingerprint, position);
  }

  async remove(placeId: string, rows: PlacePhotoRow[]): Promise<void> {
    await this.repo.deletePlacePhotos(placeId, rows.map((row) => row.fingerprint));
    const { error } = await this.supabase.storage.from(this.bucket).remove(rows.map((row) => row.storage_path));
    // A file left behind is never shown again: its row is gone.
    if (error) this.log.warn({ placeId, err: error.message }, "dropped place photos' files not deleted");
  }
}

export interface IPlacePhotos {
  /**
   * `limit` of the place's photos from `offset`, in pick order, and how many it has. A kept photo
   * comes from storage; one not kept yet is fetched from Google (a billed call), returned at once and
   * kept behind the response.
   */
  page(
    place: { id: string; google_place_id: string; name: string },
    offset: number,
    limit: number,
    maxWidthPx: number,
  ): Promise<{ urls: string[]; total: number }>;
  /**
   * Brings the kept photos in step with Google's current list: positions follow the new pick and a
   * photo out of it is deleted. Never throws.
   */
  keepInStep(placeId: string, placeName: string, photos: GooglePhotoV1[]): Promise<void>;
  /** The kept photos of these places with their public URLs, each place's in the order shown. */
  keptOf(placeIds: string[]): Promise<Map<string, KeptPhoto[]>>;
  /**
   * Keeps the photos the place shows that are not kept yet, as many as `reserve` grants: for a
   * partner's pages, which are built rather than scrolled, so no view keeps them. Lists Google's
   * photos (IDs Only, not billed), then fetches each missing one (a billed photo call). `reserve`
   * reserves those calls within the month's limit, which counts them. Returns how many it kept.
   * Never throws.
   */
  fill(place: { id: string; google_place_id: string; name: string }, reserve: (wanted: number) => Promise<number>): Promise<number>;
}

/** A kept photo with the public URL it is served from. */
export type KeptPhoto = PlacePhotoRow & { url: string };

/**
 * A place's photos: up to `max`, the venue's own first, kept the first time they are shown so later
 * views make no photo call. Without a store, every photo is fetched live.
 */
export class PlacePhotos implements IPlacePhotos {
  constructor(
    private readonly google: IGooglePlacesClient,
    private readonly media: IGooglePhotoMediaClient,
    private readonly store: PlacePhotoStore | null,
    private readonly max: number,
    private readonly log: Logger,
  ) {}

  async page(
    place: { id: string; google_place_id: string; name: string },
    offset: number,
    limit: number,
    maxWidthPx: number,
  ): Promise<{ urls: string[]; total: number }> {
    const [listed, kept] = await Promise.all([this.google.getPlacePhotos(place.google_place_id), this.kept(place.id)]);
    if (listed === null) {
      // Google's list did not come: what is kept, in its order.
      const store = this.store;
      if (!store) return { urls: [], total: 0 };
      const rows = kept.slice(0, this.max);
      return { urls: rows.slice(offset, offset + limit).map((row) => store.url(row)), total: rows.length };
    }

    const pick = pickPlacePhotos(listed, place.name, this.max);
    const keptByFingerprint = new Map(kept.map((row) => [row.fingerprint, row]));
    const urls = await Promise.all(
      pick
        .slice(offset, offset + limit)
        .map((photo, index) => this.urlOf(place.id, photo, offset + index, keptByFingerprint.get(photo.fingerprint), maxWidthPx)),
    );
    void this.bringInStep(place.id, pick, kept);
    this.log.debug({ placeId: place.id, offset, total: pick.length, kept: kept.length }, "place photos served");
    return { urls: urls.filter((url): url is string => url !== null), total: pick.length };
  }

  keepInStep(placeId: string, placeName: string, photos: GooglePhotoV1[]): Promise<void> {
    return this.bringInStep(placeId, pickPlacePhotos(photos, placeName, this.max));
  }

  async keptOf(placeIds: string[]): Promise<Map<string, KeptPhoto[]>> {
    const byPlace = new Map<string, KeptPhoto[]>();
    const store = this.store;
    if (!store || placeIds.length === 0) return byPlace;
    for (const row of await store.listOf(placeIds)) {
      const photos = byPlace.get(row.place_id) ?? [];
      photos.push({ ...row, url: store.url(row) });
      byPlace.set(row.place_id, photos);
    }
    return byPlace;
  }

  async fill(place: { id: string; google_place_id: string; name: string }, reserve: (wanted: number) => Promise<number>): Promise<number> {
    const store = this.store;
    if (!store) return 0;
    try {
      const kept = await store.list(place.id);
      if (kept.length >= this.max) return 0;
      const listed = await this.google.getPlacePhotos(place.google_place_id);
      if (listed === null) return 0;
      const pick = pickPlacePhotos(listed, place.name, this.max);
      await this.bringInStep(place.id, pick, kept);

      const keptFingerprints = new Set(kept.map((row) => row.fingerprint));
      const missing = pick.flatMap((photo, position) => (keptFingerprints.has(photo.fingerprint) ? [] : [{ photo, position }]));
      if (missing.length === 0) return 0;
      const granted = await reserve(missing.length);

      let saved = 0;
      for (const { photo, position } of missing.slice(0, granted)) {
        try {
          const uri = await this.media.resolvePhotoUri(photo.name, STORED_PHOTO_WIDTH_PX, { reserved: true });
          if (!uri) continue;
          await store.save(place.id, photo, position, uri);
          saved += 1;
        } catch (err) {
          this.log.warn({ placeId: place.id, err }, "place photo not kept");
        }
      }
      this.log.info({ placeId: place.id, missing: missing.length, granted, saved }, "place photos filled");
      return saved;
    } catch (err) {
      this.log.warn({ placeId: place.id, err }, "place photos not filled");
      return 0;
    }
  }

  private async urlOf(
    placeId: string,
    photo: PickedPhoto,
    position: number,
    kept: PlacePhotoRow | undefined,
    maxWidthPx: number,
  ): Promise<string | null> {
    if (kept && this.store) return this.store.url(kept);
    const uri = await this.media.resolvePhotoUri(photo.name, maxWidthPx).catch((err: unknown) => {
      this.log.warn({ placeId, err }, "place photo not resolved");
      return null;
    });
    if (uri && this.store && maxWidthPx === STORED_PHOTO_WIDTH_PX) {
      const store = this.store;
      void store.save(placeId, photo, position, uri).catch((err: unknown) => {
        this.log.warn({ placeId, err }, "place photo not kept; it is fetched live next time");
      });
    }
    return uri;
  }

  /** The kept photos; none when there is no store or they cannot be read (then every photo is live). */
  private async kept(placeId: string): Promise<PlacePhotoRow[]> {
    if (!this.store) return [];
    try {
      return await this.store.list(placeId);
    } catch (err) {
      this.log.warn({ placeId, err }, "kept place photos not read");
      return [];
    }
  }

  private async bringInStep(placeId: string, pick: PickedPhoto[], known?: PlacePhotoRow[]): Promise<void> {
    if (!this.store) return;
    try {
      const kept = known ?? (await this.store.list(placeId));
      const positions = new Map(pick.map((photo, index) => [photo.fingerprint, index]));
      const dropped = kept.filter((row) => !positions.has(row.fingerprint));
      const moved = kept.filter((row) => positions.has(row.fingerprint) && positions.get(row.fingerprint) !== row.position);
      if (dropped.length > 0) await this.store.remove(placeId, dropped);
      for (const row of moved) await this.store.reposition(placeId, row.fingerprint, positions.get(row.fingerprint)!);
      if (dropped.length > 0 || moved.length > 0) {
        this.log.info({ placeId, dropped: dropped.length, moved: moved.length }, "kept place photos brought in step");
      }
    } catch (err) {
      this.log.warn({ placeId, err }, "kept place photos not brought in step");
    }
  }
}
