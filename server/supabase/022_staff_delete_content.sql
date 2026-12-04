-- STEP (release 166, extended in 167): a teacher / admin can edit and delete chapters, lessons, announcements and exams / homework (edu_items) on the server, whoever created them.
-- Why: the old policy (013) lets a teacher delete only rows where owner = his own id. A row made by the admin, by another login, or by an old
--      build is "deleted" by the app with an OK answer but 0 rows are removed, so the next sync brings it back.
-- Run in Supabase: SQL Editor -> paste -> Run (after 001..021, once; safe to run again).
-- Answer: how many rows were deleted. Lesson files (lesson_sources) go with the lesson; the lessons of a chapter go with the chapter (on delete cascade).

create or replace function public.staff_delete_content(p_table text, p_ids uuid[]) returns int
language plpgsql security definer set search_path = public as $$
declare n int := 0;
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  if p_table = 'lessons' then
    delete from public.lessons where id = any(p_ids);
  elsif p_table = 'chapters' then
    delete from public.chapters where id = any(p_ids);
  elsif p_table = 'announcements' then
    delete from public.announcements where id = any(p_ids);
  elsif p_table = 'edu_items' then
    delete from public.edu_items where id = any(p_ids);
  else
    raise exception 'unknown table' using errcode = '22023';
  end if;
  get diagnostics n = row_count;
  return n;
end $$;

revoke execute on function public.staff_delete_content(text, uuid[]) from public, anon;
grant execute on function public.staff_delete_content(text, uuid[]) to authenticated;

-- Release 167: the same for EDITING. Before, a teacher's edit of a row that another login created was refused by the server (403), stayed in the app's
-- outbox and could hold back the pull. Now any teacher / admin may write these rows (insert, edit, delete). The owner column is not changed by an edit.
drop policy if exists chapters_write on public.chapters;
create policy chapters_write on public.chapters for all to authenticated
  using (public.is_staff()) with check (public.is_staff());
drop policy if exists lessons_write on public.lessons;
create policy lessons_write on public.lessons for all to authenticated
  using (public.is_staff()) with check (public.is_staff());
drop policy if exists sources_write on public.lesson_sources;
create policy sources_write on public.lesson_sources for all to authenticated
  using (public.is_staff()) with check (public.is_staff());
drop policy if exists announcements_write on public.announcements;
create policy announcements_write on public.announcements for all to authenticated
  using (public.is_staff()) with check (public.is_staff());
drop policy if exists edu_items_write on public.edu_items;
create policy edu_items_write on public.edu_items for all to authenticated
  using (public.is_staff()) with check (public.is_staff());

-- Check (optional): rows that only the admin can delete today (owner is not a teacher of this school) --
--   select l.id, l.title, p.email, p.role from public.lessons l join public.profiles p on p.id = l.owner order by p.email;
