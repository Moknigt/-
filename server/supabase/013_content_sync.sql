-- STEP 6 (release 121): chapters and lessons are mirrored from the apps (Android first). Run in Supabase: SQL Editor -> paste -> Run
-- (after 001..012, once; safe to run again). No Edge Function changes.
-- What it does:
--  1) chapters / lessons get `grade` (the class, '' = every class) and `position` (the order the teacher sees).
--  2) `owner` defaults to auth.uid(): the app never sends it, so an admin editing a teacher's row never takes it over.
--  3) the class lock now lives here: a student reads (and plays) only the content of HIS class or of every class ('').
--  4) the admin may edit / delete any chapter or lesson (the admin screens already did that locally).

alter table public.chapters add column if not exists grade text not null default '' check (length(grade) <= 80);
alter table public.chapters add column if not exists position int not null default 0;
alter table public.lessons  add column if not exists grade text not null default '' check (length(grade) <= 80);
alter table public.lessons  add column if not exists position int not null default 0;

alter table public.chapters alter column owner set default auth.uid();
alter table public.lessons  alter column owner set default auth.uid();

create index if not exists chapters_order on public.chapters(position, created_at);
create index if not exists lessons_order  on public.lessons(position, created_at);

-- the class of the signed-in user ('' = none). security definer: profiles has its own row level security.
create or replace function public.my_grade() returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select p.grade from public.profiles p where p.id = auth.uid()), '')
$$;
grant execute on function public.my_grade() to authenticated;

-- the ONE decision function (001) + the class lock for students
create or replace function public.can_view_lesson(p_lesson uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.lessons l
    left join public.chapters c on c.id = l.chapter_id
    where l.id = p_lesson and (
      l.owner = auth.uid() or public.is_role('admin')
      or (public.is_role('student') and l.published
          and (l.grade = '' or l.grade = public.my_grade())
          and (
            (l.price = 0 and coalesce(c.price,0) = 0)
            or exists (select 1 from public.grants g
                        where g.student = auth.uid() and g.revoked_at is null
                          and ((g.target_type = 'lesson'  and g.target_id = l.id)
                            or (g.target_type = 'chapter' and g.target_id = l.chapter_id)))
      ))
    )
  )
$$;

drop policy if exists chapters_read on public.chapters;
create policy chapters_read on public.chapters for select to authenticated
  using (public.is_staff() or grade = '' or grade = public.my_grade());
drop policy if exists chapters_write on public.chapters;
create policy chapters_write on public.chapters for all to authenticated
  using (public.is_role('admin') or (public.is_staff() and owner = auth.uid()))
  with check (public.is_role('admin') or (public.is_staff() and owner = auth.uid()));

drop policy if exists lessons_read on public.lessons;
create policy lessons_read on public.lessons for select to authenticated
  using (owner = auth.uid() or public.is_role('admin')
         or (published and (public.is_staff() or grade = '' or grade = public.my_grade())));   -- metadata only: no source here
drop policy if exists lessons_write on public.lessons;
create policy lessons_write on public.lessons for all to authenticated      -- includes DELETE
  using (public.is_role('admin') or (public.is_staff() and owner = auth.uid()))
  with check (public.is_role('admin') or (public.is_staff() and owner = auth.uid()));

drop policy if exists sources_write on public.lesson_sources;
create policy sources_write on public.lesson_sources for all to authenticated
  using (exists (select 1 from public.lessons l where l.id = lesson_id and public.is_staff()
                  and (l.owner = auth.uid() or public.is_role('admin'))))
  with check (exists (select 1 from public.lessons l where l.id = lesson_id and public.is_staff()
                  and (l.owner = auth.uid() or public.is_role('admin'))));
