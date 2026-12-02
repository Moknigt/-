-- Local test of 012_lock_grade.sql on Postgres 16 with a stub of Supabase's auth schema. Not for production.
-- Run: psql -v ON_ERROR_STOP=1 -f test_012.sql      (every check says PASS; a FAIL stops it)
create role anon nologin; create role authenticated nologin; create role service_role nologin;
create schema auth;
create table auth.users(id uuid primary key default gen_random_uuid(), email text default '', raw_user_meta_data jsonb default '{}');
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.uid', true),'')::uuid $$;
grant usage on schema auth, public to authenticated, anon, service_role;
\i 001_accounts.sql
\i 004_admin_control.sql
\i 006_admin_students.sql
\i 012_lock_grade.sql
grant select, insert, update, delete on public.profiles to authenticated;
revoke update on public.profiles from authenticated; grant update (full_name, phone) on public.profiles to authenticated;
insert into auth.users(id, email, raw_user_meta_data) values
 ('00000000-0000-0000-0000-0000000000ad','admin@x.com','{}'),
 ('00000000-0000-0000-0000-0000000000a1','teacher@x.com','{}'),
 ('00000000-0000-0000-0000-0000000000b1','s1@x.com','{"grade":"G1"}'),
 ('00000000-0000-0000-0000-0000000000b2','s2@x.com','{"grade":"G2"}');
update public.profiles set role='admin' where id='00000000-0000-0000-0000-0000000000ad';
update public.profiles set role='teacher' where id='00000000-0000-0000-0000-0000000000a1';

create or replace function public.t_check(label text, ok boolean) returns void language plpgsql as $$
begin if ok then raise notice 'PASS  %', label; else raise exception 'FAIL  %', label; end if; end $$;
grant execute on function public.t_check(text, boolean) to authenticated;

\echo == the class comes from sign-up
select public.t_check('sign-up wrote the class', (select grade from public.profiles where id='00000000-0000-0000-0000-0000000000b1') = 'G1');

\echo == a student cannot change his own class (grant)
set role authenticated; set test.uid = '00000000-0000-0000-0000-0000000000b1';
do $$ begin
  begin update public.profiles set grade = 'G2' where id = auth.uid(); perform public.t_check('student update of grade refused', false);
  exception when insufficient_privilege then perform public.t_check('student update of grade refused (grant)', true); end;
end $$;
update public.profiles set full_name = 'New Name', phone = '01000000000' where id = auth.uid();
select public.t_check('student can still change name / phone', (select full_name from public.profiles where id = auth.uid()) = 'New Name');
reset role;

\echo == second layer: grant given back by an old file, the trigger still refuses
grant update (grade) on public.profiles to authenticated;
set role authenticated; set test.uid = '00000000-0000-0000-0000-0000000000b1';
do $$ begin
  begin update public.profiles set grade = 'G2' where id = auth.uid(); perform public.t_check('student update of grade refused (trigger)', false);
  exception when insufficient_privilege then perform public.t_check('student update of grade refused (trigger)', true); end;
end $$;
set test.uid = '00000000-0000-0000-0000-0000000000a1';
do $$ begin
  begin update public.profiles set grade = 'G3' where id = auth.uid(); perform public.t_check('teacher update of his own grade refused', false);
  exception when insufficient_privilege then perform public.t_check('teacher update of his own grade refused (trigger)', true); end;
end $$;
reset role;
revoke update (grade) on public.profiles from authenticated;
select public.t_check('class unchanged after the attempts', (select grade from public.profiles where id='00000000-0000-0000-0000-0000000000b1') = 'G1');

\echo == admin_set_grade
set role authenticated; set test.uid = '00000000-0000-0000-0000-0000000000b1';
do $$ begin
  begin perform public.admin_set_grade('s2@x.com','G1'); perform public.t_check('student calling admin_set_grade refused', false);
  exception when insufficient_privilege then perform public.t_check('student calling admin_set_grade refused', true); end;
end $$;
set test.uid = '00000000-0000-0000-0000-0000000000a1';
do $$ begin
  begin perform public.admin_set_grade('s2@x.com','G1'); perform public.t_check('teacher calling admin_set_grade refused', false);
  exception when insufficient_privilege then perform public.t_check('teacher calling admin_set_grade refused', true); end;
end $$;
set test.uid = '00000000-0000-0000-0000-0000000000ad';
select public.t_check('admin changes a class', public.admin_set_grade('S2@X.com ', 'G3'));
select public.t_check('the class really changed', (select grade from public.profiles where id='00000000-0000-0000-0000-0000000000b2') = 'G3');
select public.t_check('unknown email gives false', not public.admin_set_grade('nobody@x.com', 'G1'));
select public.t_check('a teacher email gives false (students only)', not public.admin_set_grade('teacher@x.com', 'G1'));
do $$ begin
  begin perform public.admin_set_grade('s2@x.com', repeat('x', 81)); perform public.t_check('81-character class refused', false);
  exception when invalid_parameter_value then perform public.t_check('81-character class refused', true); end;
end $$;
select public.t_check('empty class allowed', public.admin_set_grade('s2@x.com', ''));
select public.t_check('admin removes student s1', public.remove_student('s1@x.com'));
select public.t_check('removed student: admin_set_grade false', not public.admin_set_grade('s1@x.com', 'G2'));
reset role;

\echo == owner in the SQL Editor (no auth.uid) can still fix a class by hand
update public.profiles set grade = 'G9' where id = '00000000-0000-0000-0000-0000000000b2';
select public.t_check('owner edit by hand works', (select grade from public.profiles where id='00000000-0000-0000-0000-0000000000b2') = 'G9');
\echo ALL PASS
