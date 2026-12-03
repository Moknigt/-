-- Release 141: structural check for teacher_list_students. Run after 017_teacher_list_students.sql.
select
  p.proname,
  p.prosecdef as security_definer,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated_can_execute,
  has_function_privilege('anon', p.oid, 'EXECUTE') as anon_can_execute
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and p.proname = 'teacher_list_students';
-- Expected: one row; security_definer = true; authenticated_can_execute = true; anon_can_execute = false.

-- App acceptance: a student signs up on phone A; the teacher opens the Students tab on phone B -> the student is listed
-- (name, phone, class, activated, his unused code). A student account calling the RPC gets 'teachers only' (42501).
