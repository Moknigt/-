-- STEP (release 141): the teacher sees ALL students from the server, not only the ones created on his own phone.
-- Run in Supabase: SQL Editor -> paste -> Run (after 001..016, once; safe to run again).
-- Read-only. Teachers/admins only (is_staff). Returns every active, not-removed student account that has an email,
-- with the activation flag and the student's still-unused activation code ('' when there is none). Never returns a password.

create or replace function public.teacher_list_students()
returns table (email text, full_name text, phone text, grade text, activated boolean, code text)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  return query
    select p.email, p.full_name, p.phone, p.grade, p.activated,
           coalesce((select a.code from public.activation_codes a where a.student = p.id and a.used_at is null), '')
      from public.profiles p
     where p.role = 'student' and p.removed_at is null and p.active and p.email <> ''
     order by p.created_at, p.id;
end $$;

revoke execute on function public.teacher_list_students() from public, anon;
grant execute on function public.teacher_list_students() to authenticated;
