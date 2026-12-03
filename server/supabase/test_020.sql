-- Release 156: structural checks for 020_announcements.sql. Run after it.
-- 1) row level security is ON and anon can read nothing
select c.relname, c.relrowsecurity as rls_on,
       has_table_privilege('anon', c.oid, 'SELECT') as anon_can_select,
       has_table_privilege('authenticated', c.oid, 'INSERT') as authenticated_can_insert
from pg_class c join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relname = 'announcements';
-- Expected: one row; rls_on = true; anon_can_select = false; authenticated_can_insert = true (RLS then limits it to teacher / admin).

-- 2) the two policies
select policyname, cmd from pg_policies where schemaname = 'public' and tablename = 'announcements' order by policyname;
-- Expected: announcements_read (SELECT), announcements_write (ALL).

-- App acceptance (two phones, real accounts):
--  a) the teacher posts an announcement on phone A -> the ACTIVATED student of that class sees it (Subjects > Announcements and the Home list) on phone B
--     after the screen comes to the front; a student of another class does not see it.
--  b) the teacher edits it on A -> the title / text change on B, the posting date stays.
--  c) the teacher deletes it on A -> it disappears on B.
--  d) a second phone signed in as the same teacher shows the same list (a teacher / admin pulls every 30 s).
--  e) a student cannot insert / update / delete a row (RLS: new row violates row-level security policy).
