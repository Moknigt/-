-- Release 128: structural checks for teacher_list_grant_log_email.
-- Run after 015_grant_log_email.sql in Supabase SQL Editor.
-- The final behaviour check must be done in the app with a signed-in teacher and a real student email.

select
  p.proname,
  p.prosecdef as security_definer,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated_can_execute,
  has_function_privilege('anon', p.oid, 'EXECUTE') as anon_can_execute
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname = 'teacher_list_grant_log_email';

-- Expected: one row; security_definer = true; authenticated_can_execute = true; anon_can_execute = false.
-- Account-link check (admin / SQL editor only): compare the app's student email with auth.users.email.
select lower(u.email) as normalized_auth_email, p.role, p.active, p.full_name
from auth.users u
join public.profiles p on p.id = u.id
where lower(u.email) = lower(trim('replace-with-student-email@example.com'));

-- App acceptance: teacher opens a UUID lesson/course for the student, then revokes it.
-- The profile's access log must show two server rows (grant then revoke), even after a refresh or sign-in on another device.
-- A different student must not be able to request this history; a student account must not be able to call the RPC.
