-- place_photos.width and height are the kept file's size, read from its bytes when it is stored.
--
-- They were Google's original size (20261212120000_place_google_refresh.sql) while the file is the
-- copy Google scaled down to 800 px wide, so the partner API described a different image than the
-- one at its URL. The scaled side cannot be worked out from Google's size: Google rounds it its own
-- way (2287 × 800 / 3470 = 527.3 came back 528). The backend now reads the size from the file, and
-- backend/scripts/backfill-place-photo-sizes.ts measures the photos kept before.
--
-- From the same release a photo is kept 1600 px wide as `<fingerprint>-<width>w.jpg`, with an 800 px
-- copy for Stashh's photo strip beside it when it is wider (`stripPathOf`); the row names the kept
-- file. Nothing in the schema changes for that.
--
-- Comments only: safe to run twice.

comment on column public.place_photos.width is
  'The kept file''s width in pixels, read from the file when it was stored.';
comment on column public.place_photos.height is
  'The kept file''s height in pixels, read from the file when it was stored.';
