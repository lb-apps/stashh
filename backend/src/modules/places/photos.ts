import { createHash } from "node:crypto";
import type { SupabaseClient } from "@supabase/supabase-js";
import sharp from "sharp";
import type { Logger } from "../../lib/logger.js";
import type { IGooglePlacesClient } from "../../services/google/google-places-client.js";
import type { IGooglePhotoMediaClient } from "../../services/google/google-photo-media-client.js";
import type { GooglePhotoV1 } from "../../services/google/types.js";
import type { Database } from "../../types/database.js";
import type { PlacePhotoRow, PlacesRepository } from "./repository.js";

/** A photo whose longer side is under this looks soft on a phone; it goes after the others. */
const SHARP_LONG_SIDE_PX = 800;

/**
 * The width Stashh keeps a photo at: a photo across a phone at 3x (1320 px for 440 points) and a
 * partner's pages at 2x. Google returns a narrower photo as it is.
 */
export const STORED_PHOTO_WIDTH_PX = 1600;

/** The width of the copy Stashh's own photo strip shows: its widest tile is 240 points, 720 px at 3x. */
export const STRIP_PHOTO_WIDTH_PX = 800;

/** The width Stashh kept photos at until 2026-12-14, in files whose names carry no width. */
const LEGACY_STORED_PHOTO_WIDTH_PX = 800;

/** A kept file's name since 2026-12-14: `<place>/<fingerprint>-<width>w.jpg`. */
const KEPT_FILE_NAME = /^(.*)-(\d+)w\.jpg$/;

/** The quality of the JPEGs Stashh encodes itself; Google's own JPEG is kept as it came. */
const JPEG_QUALITY = 82;

/** One of a place's photos as Stashh shows it, with what it takes to credit and keep it. */
export interface PickedPhoto {
  /** Google's name for the photo in this answer only: it expires. */
  name: string;
  /** Names the same photo in every answer (`photoFingerprint`). */
  fingerprint: string;
  /** Google's original size, which ranks the photo; a kept file is at most `STORED_PHOTO_WIDTH_PX` wide. */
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

/**
 * A photo file's size in pixels, read from its bytes. A kept photo's size cannot be worked out from
 * Google's: Google scales it down to the stored width and rounds the other side its own way (2287 ×
 * 800 / 3470 = 527.3 came back 528). The size is the one the file shows at, after any EXIF turn.
 * Throws when the bytes are not an image.
 */
export async function photoFileSize(bytes: Uint8Array): Promise<{ width: number; height: number; format: string }> {
  try {
    const { autoOrient, format } = await sharp(bytes).metadata();
    return { width: autoOrient.width, height: autoOrient.height, format };
  } catch (err) {
    throw new Error("photo download is not an image", { cause: err });
  }
}

/** A JPEG file and its size. */
interface JpegFile {
  bytes: Uint8Array;
  width: number;
  height: number;
}

/** The photo as kept: Google's JPEG as it came (no second compression), any other format as a JPEG. */
async function keptJpeg(bytes: Uint8Array): Promise<JpegFile> {
  const size = await photoFileSize(bytes);
  if (size.format === "jpeg") return { bytes, width: size.width, height: size.height };
  const { data, info } = await sharp(bytes)
    .autoOrient()
    .flatten({ background: "#ffffff" })
    .jpeg({ quality: JPEG_QUALITY, mozjpeg: true })
    .toBuffer({ resolveWithObject: true });
  return { bytes: new Uint8Array(data), width: info.width, height: info.height };
}

/** The strip's copy of a kept photo wider than the strip; none for a narrower one. */
async function stripJpeg(kept: JpegFile): Promise<JpegFile | null> {
  if (kept.width <= STRIP_PHOTO_WIDTH_PX) return null;
  const { data, info } = await sharp(kept.bytes)
    .autoOrient()
    .resize({ width: STRIP_PHOTO_WIDTH_PX })
    .jpeg({ quality: JPEG_QUALITY, mozjpeg: true })
    .toBuffer({ resolveWithObject: true });
  return { bytes: new Uint8Array(data), width: info.width, height: info.height };
}

/** A kept file's name says its width, so a wider copy of the same photo gets a new address. */
function keptPath(placeId: string, fingerprint: string, width: number): string {
  return `${placeId}/${fingerprint}-${width}w.jpg`;
}

/**
 * The file Stashh's photo strip shows for a kept photo: the strip's copy beside a file wider than the
 * strip, else the kept file itself. A photo kept before 2026-12-14 is one 800 px file whose name
 * carries no width.
 */
export function stripPathOf(row: Pick<PlacePhotoRow, "storage_path">): string {
  const named = KEPT_FILE_NAME.exec(row.storage_path);
  if (!named || Number(named[2]) <= STRIP_PHOTO_WIDTH_PX) return row.storage_path;
  return `${named[1]}-${STRIP_PHOTO_WIDTH_PX}w.jpg`;
}

/** Whether a kept photo's file is narrower than Stashh would keep it now, so it is fetched again. */
function isOutgrown(row: PlacePhotoRow, photo: PickedPhoto): boolean {
  return row.width !== null && photo.width !== null && row.width < Math.min(photo.width, STORED_PHOTO_WIDTH_PX);
}

/**
 * Whether a kept photo is as wide as Stashh keeps one now, known without asking Google: a file
 * narrower than the width it was fetched at is as wide as Google has it.
 */
function isSettled(row: PlacePhotoRow): boolean {
  if (row.width === null || row.width >= STORED_PHOTO_WIDTH_PX) return true;
  const fetchedAt = KEPT_FILE_NAME.test(row.storage_path) ? STORED_PHOTO_WIDTH_PX : LEGACY_STORED_PHOTO_WIDTH_PX;
  return row.width < fetchedAt;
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
  /** The kept file, at most `STORED_PHOTO_WIDTH_PX` wide. */
  url(row: PlacePhotoRow): string;
  /** The copy Stashh's photo strip shows (`stripPathOf`). */
  stripUrl(row: PlacePhotoRow): string;
  /**
   * Downloads the photo from `sourceUri` and keeps it at `position` as a JPEG, with the strip's copy
   * beside it and the size of the file kept. A `replacing` copy's files go once the new ones are kept.
   */
  save(placeId: string, photo: PickedPhoto, position: number, sourceUri: string, replacing?: PlacePhotoRow): Promise<void>;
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
    return this.publicUrl(row.storage_path);
  }

  stripUrl(row: PlacePhotoRow): string {
    return this.publicUrl(stripPathOf(row));
  }

  async save(placeId: string, photo: PickedPhoto, position: number, sourceUri: string, replacing?: PlacePhotoRow): Promise<void> {
    const response = await fetch(sourceUri);
    if (!response.ok) throw new Error(`photo download answered ${response.status}`);
    const kept = await keptJpeg(new Uint8Array(await response.arrayBuffer()));
    const strip = await stripJpeg(kept);
    const path = keptPath(placeId, photo.fingerprint, kept.width);
    await this.upload(path, kept);
    if (strip) await this.upload(keptPath(placeId, photo.fingerprint, strip.width), strip);
    await this.repo.upsertPlacePhoto({
      place_id: placeId,
      fingerprint: photo.fingerprint,
      position,
      storage_path: path,
      width: kept.width,
      height: kept.height,
      author_name: photo.authorName,
      author_uri: photo.authorUri,
      from_venue: photo.fromVenue,
      google_maps_uri: photo.googleMapsUri,
      stored_at: new Date().toISOString(),
    });
    if (replacing) {
      const keptNow = new Set([path, stripPathOf({ storage_path: path })]);
      const gone = filesOf(replacing).filter((file) => !keptNow.has(file));
      if (gone.length > 0) await this.removeFiles(placeId, gone);
    }
  }

  reposition(placeId: string, fingerprint: string, position: number): Promise<void> {
    return this.repo.setPlacePhotoPosition(placeId, fingerprint, position);
  }

  async remove(placeId: string, rows: PlacePhotoRow[]): Promise<void> {
    await this.repo.deletePlacePhotos(placeId, rows.map((row) => row.fingerprint));
    await this.removeFiles(placeId, rows.flatMap(filesOf));
  }

  private publicUrl(path: string): string {
    return this.supabase.storage.from(this.bucket).getPublicUrl(path).data.publicUrl;
  }

  private async upload(path: string, file: JpegFile): Promise<void> {
    const { error } = await this.supabase.storage
      .from(this.bucket)
      .upload(path, file.bytes, { contentType: "image/jpeg", upsert: true, cacheControl: "2592000" });
    if (error) throw error;
  }

  /** Never throws: a file left behind is never shown again, as no row points at it. */
  private async removeFiles(placeId: string, paths: string[]): Promise<void> {
    const { error } = await this.supabase.storage.from(this.bucket).remove(paths);
    if (error) this.log.warn({ placeId, err: error.message }, "dropped place photos' files not deleted");
  }
}

/** A kept photo's files: the kept file and, beside a wider one, the strip's copy. */
function filesOf(row: Pick<PlacePhotoRow, "storage_path">): string[] {
  const strip = stripPathOf(row);
  return strip === row.storage_path ? [row.storage_path] : [row.storage_path, strip];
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

/** The kept copy for an ask `maxWidthPx` wide: the strip's when it is wide enough, else the kept file. */
function servedUrl(store: PlacePhotoStore, row: PlacePhotoRow, maxWidthPx: number): string {
  return maxWidthPx <= STRIP_PHOTO_WIDTH_PX ? store.stripUrl(row) : store.url(row);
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
      return { urls: rows.slice(offset, offset + limit).map((row) => servedUrl(store, row, maxWidthPx)), total: rows.length };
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
      if (kept.length >= this.max && kept.every(isSettled)) return 0;
      const listed = await this.google.getPlacePhotos(place.google_place_id);
      if (listed === null) return 0;
      const pick = pickPlacePhotos(listed, place.name, this.max);
      await this.bringInStep(place.id, pick, kept);

      // Not kept yet, or kept narrower than Stashh keeps a photo now.
      const keptByFingerprint = new Map(kept.map((row) => [row.fingerprint, row]));
      const missing = pick.flatMap((photo, position) => {
        const replacing = keptByFingerprint.get(photo.fingerprint);
        return replacing && !isOutgrown(replacing, photo) ? [] : [{ photo, position, replacing }];
      });
      if (missing.length === 0) return 0;
      const granted = await reserve(missing.length);

      let saved = 0;
      for (const { photo, position, replacing } of missing.slice(0, granted)) {
        try {
          const uri = await this.media.resolvePhotoUri(photo.name, STORED_PHOTO_WIDTH_PX, { reserved: true });
          if (!uri) continue;
          await store.save(place.id, photo, position, uri, replacing);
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
    const store = this.store;
    if (kept && store) return servedUrl(store, kept, maxWidthPx);
    // A photo that will be kept is fetched once, at the kept width, and shown at that width this time.
    const width = store ? STORED_PHOTO_WIDTH_PX : maxWidthPx;
    const uri = await this.media.resolvePhotoUri(photo.name, width).catch((err: unknown) => {
      this.log.warn({ placeId, err }, "place photo not resolved");
      return null;
    });
    if (uri && store) {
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
