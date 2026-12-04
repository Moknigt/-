-- STEP (release 166): the teacher can remove a student on the server (before, only the admin could, so the student came back at the next sync).
-- Run in Supabase: SQL Editor -> paste -> Run (after 001..020, once; safe to run again).
-- Same effect as remove_student (006): the account is switched off and marked removed (kept for the log), not erased.
-- Answer: true = removed, false = no such student (or already removed).

create or replace function public.teacher_remove_student(p_email text) returns boolean
language plpgsql security definer set search_path = public as $$
declare t public.profiles;
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  select * into t from public.profiles
   where role = 'student' and lower(email) = lower(trim(coalesce(p_email, ''))) and removed_at is null
   for update;
  if not found then return false; end if;
  update public.profiles
     set active = false, removed_at = now(), removed_by = auth.uid(), removed_reason = 'removed by teacher'
   where id = t.id;
  return true;
end $$;

revoke execute on function public.teacher_remove_student(text) from public, anon;
grant execute on function public.teacher_remove_student(text) to authenticated;
