-- STEP (release 156): ANNOUNCEMENTS live on the server (Android first). Run in Supabase: SQL Editor -> paste -> Run
-- (after 001..019, once; safe to run again). No Edge Function changes.
-- What it does:
--  1) announcements: one row per teacher announcement (title + text), with `grade` (the class, '' = every class).
--     `owner` defaults to auth.uid() (the app never sends it, so an admin editing a teacher's row never takes it over).
--     `created_at` is the posting date the apps show; the apps send it, so an edit keeps the original date.
--  2) Teacher / admin: read everything and write their own rows (admin any row), DELETE included.
--     Student: read only, only the announcements of HIS class (or of every class) and only when ACTIVATED (016) - same rule as edu_items (018).
--  3) Existing data: nothing is changed. Old local announcements (12-letter ids) are re-numbered to uuids and sent by the app itself
--     the first time a teacher / admin is signed in (the same way release 148 did it for exams).
-- ANNOUNCEMENTS_SYNC: the columns the apps map (never rename): id, grade, title, body, created_at.

create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null default auth.uid() references public.profiles(id),
  grade text not null default '' check (length(grade) <= 80),
  title text not null default '' check (length(title) <= 200),
  body text not null default '' check (length(body) <= 4000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists announcements_order on public.announcements(created_at desc);
alter table public.announcements enable row level security;

create or replace function public.announcements_touch() returns trigger
language plpgsql set search_path = public as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists announcements_touch on public.announcements;
create trigger announcements_touch before insert or update on public.announcements
  for each row execute function public.announcements_touch();

drop policy if exists announcements_read on public.announcements;
create policy announcements_read on public.announcements for select to authenticated
  using (owner = auth.uid() or public.is_staff()
         or (public.is_role('student') and public.is_activated() and (grade = '' or grade = public.my_grade())));
drop policy if exists announcements_write on public.announcements;
create policy announcements_write on public.announcements for all to authenticated      -- includes DELETE
  using (public.is_role('admin') or (public.is_staff() and owner = auth.uid()))
  with check (public.is_role('admin') or (public.is_staff() and owner = auth.uid()));

revoke all on public.announcements from anon;
grant select, insert, update, delete on public.announcements to authenticated;
