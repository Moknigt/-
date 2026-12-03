-- STEP (release 153): ACCOUNT PHOTOS ON THE SERVER. Run in Supabase: SQL Editor -> paste -> Run (after 001..018, once; safe to run again).
-- One small JPEG per account: bucket `avatars` (PRIVATE), file  <user id>/avatar.jpg.
--   - a user writes / replaces / deletes ONLY his own file (his folder = his auth.uid());
--   - a user reads his own file; teachers / admins (is_staff) read every file;
--   - max 512 KB, JPEG only. The app already shrinks the photo to 512 px.
-- The app reads with the signed-in token (GET /storage/v1/object/authenticated/avatars/<uid>/avatar.jpg), so no public link exists.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 524288, array['image/jpeg'])
on conflict (id) do update set public = false, file_size_limit = 524288, allowed_mime_types = array['image/jpeg'];

drop policy if exists avatars_read   on storage.objects;
drop policy if exists avatars_insert on storage.objects;
drop policy if exists avatars_update on storage.objects;
drop policy if exists avatars_delete on storage.objects;

create policy avatars_read on storage.objects for select to authenticated
  using (bucket_id = 'avatars' and ((storage.foldername(name))[1] = auth.uid()::text or public.is_staff()));

create policy avatars_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and name = auth.uid()::text || '/avatar.jpg');

create policy avatars_update on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and name = auth.uid()::text || '/avatar.jpg')
  with check (bucket_id = 'avatars' and name = auth.uid()::text || '/avatar.jpg');

create policy avatars_delete on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and name = auth.uid()::text || '/avatar.jpg');
