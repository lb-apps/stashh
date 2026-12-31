import { randomUUID } from "node:crypto";
import type { SupabaseClient } from "@supabase/supabase-js";
import sharp from "sharp";
import { AppHttpError } from "../../errors/appHttpError.js";
import type { Database } from "../../types/database.js";

export const PROFILE_PHOTOS_BUCKET = "profile-photos";
/** The side of the square kept: twice the largest circle a phone draws it in. */
export const PROFILE_PHOTO_SIDE_PX = 640;
/** The largest upload. The app sends a reduced JPEG, far below it. */
export const PROFILE_PHOTO_UPLOAD_LIMIT = "8mb";
/** Above this many pixels a file is a decompression bomb, not a photo. */
const MAX_INPUT_PIXELS = 50_000_000;
const JPEG_QUALITY = 85;

/**
 * The upload as a square JPEG, upright. Written from the pixels alone, so the camera's metadata,
 * where the photo was taken included, is never stored.
 */
export async function profilePhotoJpeg(upload: Uint8Array): Promise<Buffer> {
  try {
    return await sharp(upload, { limitInputPixels: MAX_INPUT_PIXELS })
      .autoOrient()
      .resize({ width: PROFILE_PHOTO_SIDE_PX, height: PROFILE_PHOTO_SIDE_PX, fit: "cover" })
      .flatten({ background: "#ffffff" })
      .jpeg({ quality: JPEG_QUALITY, mozjpeg: true })
      .toBuffer();
  } catch {
    throw new AppHttpError(400, "The upload is not a photo that can be read", "INVALID_PHOTO");
  }
}

/** The files behind profile photos. A person's are all under their id, so erasing takes no lookup. */
export class ProfilePhotoStorage {
  constructor(private readonly serviceSupabase: SupabaseClient<Database>) {}

  /** Stores a photo under a new name, since a public file is cached by its address. */
  async save(userId: string, jpeg: Uint8Array): Promise<{ path: string; url: string }> {
    const path = `${userId}/${randomUUID()}.jpg`;
    const { error } = await this.bucket.upload(path, jpeg, { contentType: "image/jpeg", cacheControl: "31536000" });
    if (error) throw error;
    return { path, url: this.bucket.getPublicUrl(path).data.publicUrl };
  }

  /** Removes every photo of a person, except the one at `keeping`. */
  async clear(userId: string, keeping?: string): Promise<void> {
    const { data, error } = await this.bucket.list(userId);
    if (error) throw error;
    const paths = data.map((file) => `${userId}/${file.name}`).filter((path) => path !== keeping);
    if (paths.length === 0) return;
    const removal = await this.bucket.remove(paths);
    if (removal.error) throw removal.error;
  }

  private get bucket() {
    return this.serviceSupabase.storage.from(PROFILE_PHOTOS_BUCKET);
  }
}
