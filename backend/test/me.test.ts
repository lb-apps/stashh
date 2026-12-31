import type { SupabaseClient } from "@supabase/supabase-js";
import sharp from "sharp";
import { describe, expect, it } from "vitest";
import { PROFILE_PHOTO_SIDE_PX, ProfilePhotoStorage, profilePhotoJpeg } from "../src/modules/me/photo.js";
import type { MeRepository, ProfileRows } from "../src/modules/me/repository.js";
import { MeService } from "../src/modules/me/service.js";
import type { Database } from "../src/types/database.js";

const service = (rows: ProfileRows) =>
  new MeService({ getProfileRows: async () => rows } as unknown as MeRepository, {} as ProfilePhotoStorage);

describe("MeService.getMe", () => {
  it("shows the Instagram name and username the account is linked to", async () => {
    const me = await service({
      user: { created_at: "2026-10-14T08:00:00Z", avatar_url: null },
      instagram: { username: "emir.erdo", display_name: "Emir" },
      savedCount: 12,
    }).getMe("user-1");
    expect(me).toEqual({
      user_id: "user-1",
      display_name: "Emir",
      instagram_username: "emir.erdo",
      photo_url: null,
      created_at: "2026-10-14T08:00:00Z",
      saved_count: 12,
    });
  });

  it("has no Instagram fields for an account not linked to Instagram", async () => {
    const me = await service({ user: { created_at: "2026-04-09T08:00:00Z", avatar_url: null }, instagram: null, savedCount: 0 }).getMe("user-2");
    expect(me).toMatchObject({ display_name: null, instagram_username: null, saved_count: 0 });
  });

  it("is a 404 when the account is gone", async () => {
    await expect(service({ user: null, instagram: null, savedCount: 0 }).getMe("user-3")).rejects.toMatchObject({ status: 404 });
  });
});

/** A bucket in memory, with the calls the photo storage makes. */
function bucket() {
  const files = new Map<string, Uint8Array>();
  const from = () => ({
    upload: async (path: string, bytes: Uint8Array) => {
      files.set(path, bytes);
      return { error: null };
    },
    getPublicUrl: (path: string) => ({ data: { publicUrl: `https://files/${path}` } }),
    list: async (folder: string) => ({
      data: [...files.keys()].filter((path) => path.startsWith(`${folder}/`)).map((path) => ({ name: path.slice(folder.length + 1) })),
      error: null,
    }),
    remove: async (paths: string[]) => {
      for (const path of paths) files.delete(path);
      return { error: null };
    },
  });
  return { files, storage: new ProfilePhotoStorage({ storage: { from } } as unknown as SupabaseClient<Database>) };
}

const photo = (width: number, height: number) =>
  sharp({ create: { width, height, channels: 3, background: "#0138ff" } }).withExif({ IFD0: { Copyright: "camera" } }).jpeg().toBuffer();

describe("profile photo", () => {
  const setup = () => {
    const { files, storage } = bucket();
    const user = { created_at: "2026-10-14T08:00:00Z", avatar_url: null as string | null };
    const repo = {
      getProfileRows: async () => ({ user, instagram: null, savedCount: 0 }),
      setPhotoUrl: async (_: string, url: string | null) => void (user.avatar_url = url),
    } as unknown as MeRepository;
    return { files, service: new MeService(repo, storage) };
  };

  it("is kept as a square JPEG without the camera's metadata", async () => {
    const kept = await sharp(await profilePhotoJpeg(await photo(1200, 800))).metadata();
    expect(kept).toMatchObject({ format: "jpeg", width: PROFILE_PHOTO_SIDE_PX, height: PROFILE_PHOTO_SIDE_PX });
    expect(kept.exif).toBeUndefined();
  });

  it("takes the place of the one before, and nobody else's", async () => {
    const { files, service } = setup();
    files.set("user-2/theirs.jpg", new Uint8Array());
    const first = await service.setPhoto("user-1", await photo(300, 300));
    const second = await service.setPhoto("user-1", await photo(300, 300));
    expect(second.photo_url).not.toBe(first.photo_url);
    expect([...files.keys()].map((path) => `https://files/${path}`)).toEqual(["https://files/user-2/theirs.jpg", second.photo_url]);
  });

  it("is gone, file and all, once removed", async () => {
    const { files, service } = setup();
    await service.setPhoto("user-1", await photo(300, 300));
    expect((await service.removePhoto("user-1")).photo_url).toBeNull();
    expect(files.size).toBe(0);
  });

  it("refuses an upload that is not a photo and keeps the one there", async () => {
    const { files, service } = setup();
    await service.setPhoto("user-1", await photo(300, 300));
    await expect(service.setPhoto("user-1", new TextEncoder().encode("hello"))).rejects.toMatchObject({ status: 400, errorCode: "INVALID_PHOTO" });
    expect(files.size).toBe(1);
  });
});
