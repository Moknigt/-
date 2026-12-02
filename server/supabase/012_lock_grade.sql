-- STEP 5 (release 109): close the class (grade) hole. Run in Supabase: SQL Editor -> paste -> Run (after 001..011, once; safe to run again).
-- The hole: 001 / 004 gave every signed-in user `update (full_name, phone, grade)` on profiles, so a student could change his OWN class with one
-- direct API call, and profiles.grade is what the class lock of the PDFs (011) and later of the content reads.
-- Now: the app can only update full_name / phone. The class is chosen at sign-up (it travels in the sign-up data, the trigger writes it) and after
-- that ONLY an admin changes it, through admin_set_grade. The apps never PATCH profiles (checked in release 109), so no app changes are needed.

revoke update on public.profiles from authenticated;
grant update (full_name, phone) on public.profiles to authenticated;     -- never role / active / grade

-- Second layer: if 001 or 004 is ever run again after this file, they give the grade grant back. This trigger refuses the change anyway.
-- auth.uid() is null in the SQL Editor and for the service role, so the owner can still fix a class by hand there.
create or replace function public.profiles_grade_guard() returns trigger
language plpgsql set search_path = public as $$
begin
  if new.grade is distinct from old.grade and auth.uid() is not null and not public.is_role('admin') then
    raise exception 'only an admin changes the class' using errcode = '42501';
  end if;
  return new;
end $$;
drop trigger if exists profiles_grade_guard on public.profiles;
create trigger profiles_grade_guard before update of grade on public.profiles
  for each row execute function public.profiles_grade_guard();

-- The admin changes one student's class. Same shape as remove_student (006): by email, admins only.
-- Answer: true = changed, false = no such student (or removed). p_grade '' = no class.
create or replace function public.admin_set_grade(p_email text, p_grade text) returns boolean
language plpgsql security definer set search_path = public as $$
declare t public.profiles; g text := btrim(coalesce(p_grade, ''));
begin
  if not public.is_role('admin') then raise exception 'admins only' using errcode = '42501'; end if;
  if length(g) > 80 then raise exception 'bad grade' using errcode = '22023'; end if;     -- same limit as docs.grade (011)
  select * into t from public.profiles
   where role = 'student' and lower(email) = lower(trim(coalesce(p_email, ''))) and removed_at is null
   for update;
  if not found then return false; end if;
  update public.profiles set grade = g where id = t.id;
  return true;
end $$;

revoke execute on function public.admin_set_grade(text, text) from public, anon;
grant execute on function public.admin_set_grade(text, text) to authenticated;
