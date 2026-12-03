-- Release 148: structural checks for 018_exams_homework.sql. Run after it.
-- 1) the three tables have row level security ON and anon can read none of them
select c.relname, c.relrowsecurity as rls_on,
       has_table_privilege('anon', c.oid, 'SELECT') as anon_can_select,
       has_table_privilege('authenticated', c.oid, 'INSERT') as authenticated_can_insert
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relname in ('edu_items', 'exam_results', 'homework_submissions') order by 1;
-- Expected: rls_on = true on all three; anon_can_select = false on all three;
--           authenticated_can_insert = true ONLY for edu_items (results and answers are written by the functions below).

-- 2) the three functions are security definer, authenticated can run them, anon cannot
select p.proname, p.prosecdef as security_definer,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') as authenticated_can_execute,
       has_function_privilege('anon', p.oid, 'EXECUTE') as anon_can_execute
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public' and p.proname in ('submit_exam_result', 'submit_homework', 'grade_homework') order by 1;
-- Expected: three rows; security_definer = true; authenticated_can_execute = true; anon_can_execute = false.

-- App acceptance (two phones, real accounts):
--  a) the teacher makes a question, an exam and a homework on phone A -> the activated student of that class sees them on phone B (a student of another class does not).
--  b) the student solves the exam on B -> the teacher sees the result (who + score) on A within the next sync; the result is also on the student's other phone.
--  c) the student sends a homework answer on B -> the teacher sees the text on A, grades it -> the student sees the grade + note on B.
--  d) a student calling grade_homework gets 'teachers only' (42501); a student cannot insert into exam_results / homework_submissions directly (permission denied).
--  e) deleting an exam on A removes it, its results and (for homework) its answers on the server.
