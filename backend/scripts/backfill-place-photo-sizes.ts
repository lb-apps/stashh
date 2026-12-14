/**
 * Writes each kept place photo's real size onto its row.
 *
 * Until 2026-12-14 a kept photo's row carried Google's original size, while its file is the copy
 * Google scaled down to 800 px wide; the backend now reads the size from the file it stores
 * (`photoFileSize`). This reads every kept file and corrects the rows that differ. With the right
 * size, a photo kept at 800 px is fetched again at 1600 the next time a partner fills the place.
 * Idempotent: run it again and nothing changes.
 *
 *   npx tsx scripts/backfill-place-photo-sizes.ts --dry-run   # lists the corrections, writes nothing
 *   npx tsx scripts/backfill-place-photo-sizes.ts             # writes them, once the backend that reads sizes is live
 *
 * Reads the backend's environment (`.env`, or DOTENV_CONFIG_PATH); needs SUPABASE_SECRET_KEY.
 */
import { config } from "../src/config.js";
import { createSupabaseServiceClient } from "../src/db/supabaseClient.js";
import { photoFileSize } from "../src/modules/places/photos.js";
import type { PlacePhotoRow } from "../src/modules/places/repository.js";

type KeptPhoto = Pick<PlacePhotoRow, "place_id" | "fingerprint" | "storage_path" | "width" | "height">;

const dryRun = process.argv.includes("--dry-run");
const supabase = createSupabaseServiceClient();
const PAGE = 500;

async function keptPhotos(): Promise<KeptPhoto[]> {
  const rows: KeptPhoto[] = [];
  for (let from = 0; ; from += PAGE) {
    const { data, error } = await supabase
      .from("place_photos")
      .select("place_id, fingerprint, storage_path, width, height")
      .order("place_id")
      .order("fingerprint")
      .range(from, from + PAGE - 1);
    if (error) throw error;
    rows.push(...data);
    if (data.length < PAGE) return rows;
  }
}

async function sizeOfFile(path: string): Promise<{ width: number; height: number }> {
  const { data, error } = await supabase.storage.from(config.PLACE_PHOTOS_BUCKET).download(path);
  if (error) throw error;
  const { width, height } = await photoFileSize(new Uint8Array(await data.arrayBuffer()));
  return { width, height };
}

const totals = { photos: 0, correct: 0, corrected: 0, unread: 0 };

for (const row of await keptPhotos()) {
  totals.photos++;
  let size: { width: number; height: number };
  try {
    size = await sizeOfFile(row.storage_path);
  } catch (err) {
    totals.unread++;
    console.warn(`${row.storage_path}: not read (${err instanceof Error ? err.message : String(err)})`);
    continue;
  }
  if (size.width === row.width && size.height === row.height) {
    totals.correct++;
    continue;
  }
  console.log(`${row.storage_path}: ${row.width}x${row.height} -> ${size.width}x${size.height}`);
  if (!dryRun) {
    const { error } = await supabase
      .from("place_photos")
      .update({ width: size.width, height: size.height })
      .eq("place_id", row.place_id)
      .eq("fingerprint", row.fingerprint);
    if (error) throw error;
  }
  totals.corrected++;
}

console.log(dryRun ? "Dry run, nothing written:" : "Done:", totals);
