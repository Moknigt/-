-- Release 153: structural check for 019_avatars.sql. Run after it.
select id, public, file_size_limit, allowed_mime_types from storage.buckets where id = 'avatars';
-- Expected: one row; public = false; 524288; {image/jpeg}.
select policyname, cmd from pg_policies where schemaname = 'storage' and tablename = 'objects' and policyname like 'avatars_%' order by policyname;
-- Expected: avatars_delete (DELETE), avatars_insert (INSERT), avatars_read (SELECT), avatars_update (UPDATE).
-- App acceptance: a student picks a photo on phone A; on phone B (same account) it shows after the screen comes to the front.
