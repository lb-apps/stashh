-- Profile photos: the picture a person gives their account, shown in their own app.
--
-- Files are written and removed by the backend only (service role), under the person's id with a
-- random name, so a link cannot be guessed. `users.avatar_url` has been there since the first
-- schema; it points at the current file.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('profile-photos', 'profile-photos', true, 1048576, array['image/jpeg'])
on conflict (id) do nothing;
