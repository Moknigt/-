-- STEP (release 148): QUESTIONS, EXAMS, HOMEWORK, EXAM RESULTS and HOMEWORK ANSWERS live on the server (Android first).
-- Run in Supabase: SQL Editor -> paste -> Run (after 001..017, once; safe to run again). No Edge Function changes.
-- What it does:
--  1) edu_items: one table for the teacher's question bank, exams and homework (kind = 'question' | 'exam' | 'homework').
--     The content is one json (`data`) with the SAME short keys the apps already keep on the phone (see EXAMS_SYNC below), so Android / iPhone / Windows can share a row.
--     `grade` = the class ('' = every class), `position` = the order the teacher sees. `owner` defaults to auth.uid() (never sent by the app).
--     Teacher / admin: read + write (own rows; admin any). Student: read only, only his class (or every class) and only when ACTIVATED (016).
--  2) exam_results: one row per exam attempt. A student writes ONLY through submit_exam_result() (his own row, never anybody else's);
--     the student reads his own rows, the teacher / admin read all.
--  3) homework_submissions: one row per (homework, student). A student writes his answer ONLY through submit_homework() (and only while it is
--     not graded yet); the teacher grades ONLY through grade_homework(). The student can never write the grade or the note.
--     The photo stays on the student's phone for now (has_photo only says one exists): photo upload is a later step.
--  4) Existing data: nothing is changed. Old local exams / homework are re-numbered to uuids and sent by the apps themselves the first time a teacher signs in.
-- KNOWN LIMIT: the apps still grade the exam on the phone, so a student's phone receives the right answer of each question (`data.a`). Server-side
--  grading (answers in a table only the teacher reads) is the next step if cheating becomes a concern.

create table if not exists public.edu_items (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('question', 'exam', 'homework')),
  owner uuid not null default auth.uid() references public.profiles(id),
  grade text not null default '' check (length(grade) <= 80),
  position int not null default 0,
  data jsonb not null default '{}'::jsonb check (pg_column_size(data) <= 20000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists edu_items_kind on public.edu_items(kind, position, created_at);
alter table public.edu_items enable row level security;

create or replace function public.edu_items_touch() returns trigger
language plpgsql set search_path = public as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists edu_items_touch on public.edu_items;
create trigger edu_items_touch before insert or update on public.edu_items
  for each row execute function public.edu_items_touch();

drop policy if exists edu_items_read on public.edu_items;
create policy edu_items_read on public.edu_items for select to authenticated
  using (owner = auth.uid() or public.is_staff()
         or (public.is_role('student') and public.is_activated() and (grade = '' or grade = public.my_grade())));
drop policy if exists edu_items_write on public.edu_items;
create policy edu_items_write on public.edu_items for all to authenticated
  using (public.is_role('admin') or (public.is_staff() and owner = auth.uid()))
  with check (public.is_role('admin') or (public.is_staff() and owner = auth.uid()));
revoke all on public.edu_items from anon;
grant select, insert, update, delete on public.edu_items to authenticated;

-- ---------- exam results ----------
create table if not exists public.exam_results (
  id uuid primary key default gen_random_uuid(),
  exam_id uuid not null references public.edu_items(id) on delete cascade,
  student uuid not null references public.profiles(id),
  student_email text not null default '',
  score int not null check (score between 0 and 100),
  correct int not null check (correct >= 0),
  total int not null check (total >= 0),
  taken_at timestamptz not null default now(),
  unique (exam_id, student, taken_at)
);
create index if not exists exam_results_exam on public.exam_results(exam_id, taken_at);
alter table public.exam_results enable row level security;

drop policy if exists exam_results_read on public.exam_results;
create policy exam_results_read on public.exam_results for select to authenticated
  using (student = auth.uid() or public.is_staff());
revoke all on public.exam_results from anon, authenticated;
grant select on public.exam_results to authenticated;       -- no insert / update / delete: only submit_exam_result() writes

create or replace function public.submit_exam_result(p_exam uuid, p_score int, p_correct int, p_total int, p_taken_at timestamptz)
returns boolean
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); mail text;
begin
  if me is null or not public.is_role('student') or not public.is_activated() then raise exception 'students only' using errcode = '42501'; end if;
  if not exists (select 1 from public.edu_items e
                  where e.id = p_exam and e.kind = 'exam' and (e.grade = '' or e.grade = public.my_grade())) then
    return false;                                          -- not an exam this student may see
  end if;
  if p_total < 0 or p_correct < 0 or p_correct > p_total or p_score < 0 or p_score > 100 then return false; end if;
  select p.email into mail from public.profiles p where p.id = me;
  insert into public.exam_results(exam_id, student, student_email, score, correct, total, taken_at)
  values (p_exam, me, coalesce(mail, ''), p_score, p_correct, p_total, least(coalesce(p_taken_at, now()), now()))
  on conflict (exam_id, student, taken_at) do nothing;     -- a retry of the same attempt is not a second attempt
  return true;
end $$;
revoke execute on function public.submit_exam_result(uuid, int, int, int, timestamptz) from public, anon;
grant execute on function public.submit_exam_result(uuid, int, int, int, timestamptz) to authenticated;

-- ---------- homework answers ----------
create table if not exists public.homework_submissions (
  id uuid primary key default gen_random_uuid(),
  homework_id uuid not null references public.edu_items(id) on delete cascade,
  student uuid not null references public.profiles(id),
  student_email text not null default '',
  answer text not null default '' check (length(answer) <= 8000),
  has_photo boolean not null default false,
  grade int not null default -1 check (grade between -1 and 10),   -- -1 = not graded yet (same as the apps)
  note text not null default '' check (length(note) <= 2000),
  submitted_at timestamptz not null default now(),
  graded_at timestamptz,
  unique (homework_id, student)
);
create index if not exists homework_submissions_hw on public.homework_submissions(homework_id);
alter table public.homework_submissions enable row level security;

drop policy if exists homework_submissions_read on public.homework_submissions;
create policy homework_submissions_read on public.homework_submissions for select to authenticated
  using (student = auth.uid() or public.is_staff());
revoke all on public.homework_submissions from anon, authenticated;
grant select on public.homework_submissions to authenticated;    -- writes only through the two functions below

create or replace function public.submit_homework(p_hw uuid, p_answer text, p_has_photo boolean, p_at timestamptz)
returns boolean
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); mail text; g int;
begin
  if me is null or not public.is_role('student') or not public.is_activated() then raise exception 'students only' using errcode = '42501'; end if;
  if not exists (select 1 from public.edu_items e
                  where e.id = p_hw and e.kind = 'homework' and (e.grade = '' or e.grade = public.my_grade())) then
    return false;
  end if;
  select s.grade into g from public.homework_submissions s where s.homework_id = p_hw and s.student = me;
  if g is not null and g >= 0 then return false; end if;    -- already graded: the answer is final
  select p.email into mail from public.profiles p where p.id = me;
  insert into public.homework_submissions(homework_id, student, student_email, answer, has_photo, submitted_at)
  values (p_hw, me, coalesce(mail, ''), left(coalesce(p_answer, ''), 8000), coalesce(p_has_photo, false), least(coalesce(p_at, now()), now()))
  on conflict (homework_id, student) do update
    set answer = excluded.answer, has_photo = excluded.has_photo, submitted_at = excluded.submitted_at;
  return true;
end $$;
revoke execute on function public.submit_homework(uuid, text, boolean, timestamptz) from public, anon;
grant execute on function public.submit_homework(uuid, text, boolean, timestamptz) to authenticated;

create or replace function public.grade_homework(p_hw uuid, p_email text, p_grade int, p_note text)
returns boolean
language plpgsql security definer set search_path = public as $$
declare sid uuid;
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  if p_grade < -1 or p_grade > 10 then return false; end if;
  select id into sid from public.profiles
   where role = 'student' and lower(email) = lower(trim(coalesce(p_email, ''))) and removed_at is null;
  if sid is null then return false; end if;
  update public.homework_submissions
     set grade = p_grade, note = left(coalesce(p_note, ''), 2000), graded_at = case when p_grade >= 0 then now() else null end
   where homework_id = p_hw and student = sid;
  return found;
end $$;
revoke execute on function public.grade_homework(uuid, text, int, text) from public, anon;
grant execute on function public.grade_homework(uuid, text, int, text) to authenticated;

-- ---------- EXAMS_SYNC: the json keys of `data` (same as the apps' phone storage, never rename) ----------
--  question: {"t": text, "c": chapter, "o": [options], "a": right option index}
--  exam:     {"t": title, "o": official true/false, "q": [question uuids]}
--  homework: {"t": title, "n": note}
-- `grade` and the creation time are columns (grade, created_at), not part of `data`.
