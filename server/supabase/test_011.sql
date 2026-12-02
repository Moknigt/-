-- Local test of 011_docs.sql on Postgres 16 with a stub of Supabase's auth schema. Not for production. Run: psql -v ON_ERROR_STOP=1 -f test_011.sql
create role anon nologin; create role authenticated nologin; create role service_role nologin;
create schema auth;
create table auth.users(id uuid primary key default gen_random_uuid(), raw_user_meta_data jsonb default '{}');
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.uid', true),'')::uuid $$;
grant usage on schema auth, public to authenticated, anon, service_role;
\i 001_accounts.sql
\i 011_docs.sql
grant select, insert, update, delete on public.profiles to authenticated;
revoke update on public.profiles from authenticated; grant update (full_name, phone, grade) on public.profiles to authenticated;
grant all on all tables in schema public to service_role;
insert into auth.users(id, raw_user_meta_data) values
 ('00000000-0000-0000-0000-0000000000a1','{}'), ('00000000-0000-0000-0000-0000000000a2','{}'),
 ('00000000-0000-0000-0000-0000000000b1','{"grade":"G1"}'), ('00000000-0000-0000-0000-0000000000b2','{"grade":"G2"}');
update public.profiles set role='teacher' where id in ('00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-0000000000a2');

\echo == reserve (service side)
select public.doc_reserve('00000000-0000-0000-0000-0000000000b1','x','file','',1000) as student_reserve;                 -- teachers_only
select public.doc_reserve('00000000-0000-0000-0000-0000000000a1','','file','',1000) as empty_title;                        -- bad_title
select public.doc_reserve('00000000-0000-0000-0000-0000000000a1','t','video','',1000) as bad_kind;
select public.doc_reserve('00000000-0000-0000-0000-0000000000a1','t','file','',0) as zero_size;
select public.doc_reserve('00000000-0000-0000-0000-0000000000a1','t','file','',1073741825) as too_large;
select public.doc_reserve('00000000-0000-0000-0000-0000000000a1','Book 1','book','G1', 104857600) as big \gset
select (:'big'::json->>'docId')::uuid as d_big \gset
select 'parts of 100 MiB (expect 3: 45,45,10 MiB)' as t, idx, size_bytes, length(file_id) as idlen, file_id ~ '^[A-Za-z0-9][A-Za-z0-9._-]{0,35}$' as id_ok from public.doc_parts where doc_id = :'d_big' order by idx;
select 'sum of parts = size' as t, (select sum(size_bytes) from public.doc_parts where doc_id=:'d_big') = 104857600 as ok;
select public.doc_reserve('00000000-0000-0000-0000-0000000000a1','Small','file','', 1000) as small \gset
select (:'small'::json->>'docId')::uuid as d_small \gset
select public.doc_reserve('00000000-0000-0000-0000-0000000000a2','Other class','file','G2', 2000) as g2 \gset
select (:'g2'::json->>'docId')::uuid as d_g2 \gset
select public.doc_reserve('00000000-0000-0000-0000-0000000000a1','Fill','file','', 1073741824) as fill1 \gset
select 'quota: 1 GiB + 100 MiB + 3000 B used, next 1 GiB must be storage_full' as t, public.doc_reserve('00000000-0000-0000-0000-0000000000a1','Fill2','file','', 1073741824) as r;

\echo == nothing visible to students while uploading
set role authenticated; set test.uid = '00000000-0000-0000-0000-0000000000b1';
select 'student sees uploading docs (expect 0)' as t, count(*) from public.docs;
select 'student sees parts (expect 0)' as t, count(*) from public.doc_parts;
reset role;
select public.doc_mark_ready(:'d_big', '00000000-0000-0000-0000-0000000000a2') as stranger_ready_expect_f;
select public.doc_mark_ready(:'d_big', '00000000-0000-0000-0000-0000000000a1') as owner_ready_expect_t;
select public.doc_mark_ready(:'d_big', '00000000-0000-0000-0000-0000000000a1') as twice_expect_f;
select public.doc_mark_ready(:'d_small', '00000000-0000-0000-0000-0000000000a1') as small_ready;
select public.doc_mark_ready(:'d_g2', '00000000-0000-0000-0000-0000000000a2') as g2_ready;

\echo == class lock
set role authenticated; set test.uid = '00000000-0000-0000-0000-0000000000b1';
select 'G1 student sees (expect Book 1 + Small)' as t, title from public.docs order by title;
select 'G1 student parts (expect 3 + 1)' as t, count(*) from public.doc_parts;
set test.uid = '00000000-0000-0000-0000-0000000000b2';
select 'G2 student sees (expect Other class + Small)' as t, title from public.docs order by title;
set test.uid = '00000000-0000-0000-0000-0000000000a2';
select 'teacher 2 sees ready docs of all + his own uploading (expect Book 1, Fill?, Other class, Small)' as t, title, status from public.docs order by title;
set test.uid = '00000000-0000-0000-0000-0000000000a1';
select 'teacher 1 usage' as t, public.doc_usage();
set test.uid = '00000000-0000-0000-0000-0000000000b1';
do $$ begin perform public.doc_usage(); raise exception 'STUDENT USAGE'; exception when sqlstate '42501' then raise notice 'student doc_usage blocked OK'; end $$;

\echo == the apps cannot write
do $$ begin insert into public.docs(owner,title,size_bytes,parts) values (auth.uid(),'x',1,1); raise exception 'INSERT'; exception when insufficient_privilege then raise notice 'insert blocked OK'; end $$;
do $$ begin update public.docs set grade='G1'; raise exception 'UPDATE'; exception when insufficient_privilege then raise notice 'update blocked OK'; end $$;
do $$ begin delete from public.docs; raise exception 'DELETE'; exception when insufficient_privilege then raise notice 'delete blocked OK'; end $$;
do $$ begin perform public.doc_reserve(auth.uid(),'x','file','',1); raise exception 'EXEC'; exception when insufficient_privilege then raise notice 'doc_reserve not callable by app OK'; end $$;
do $$ begin perform public.doc_mark_ready('00000000-0000-0000-0000-000000000000', auth.uid()); raise exception 'EXEC2'; exception when insufficient_privilege then raise notice 'doc_mark_ready not callable by app OK'; end $$;
do $$ begin perform public.doc_remove_row('00000000-0000-0000-0000-000000000000'); raise exception 'EXEC3'; exception when insufficient_privilege then raise notice 'doc_remove_row not callable by app OK'; end $$;
reset role;
set role anon;
do $$ begin perform count(*) from public.docs; raise exception 'ANON'; exception when insufficient_privilege then raise notice 'anon read blocked OK'; end $$;
reset role;

\echo == delete order
select public.doc_remove_row(:'d_small') as remove_before_deleting_expect_f;
select public.doc_mark_deleting(:'d_small', '00000000-0000-0000-0000-0000000000b1') as student_expect_f;
select public.doc_mark_deleting(:'d_small', '00000000-0000-0000-0000-0000000000a2') as other_teacher_expect_f;
select public.doc_mark_deleting(:'d_small', '00000000-0000-0000-0000-0000000000a1') as owner_expect_t;
set role authenticated; set test.uid = '00000000-0000-0000-0000-0000000000b1';
select 'deleting doc hidden from student (expect only Book 1)' as t, title from public.docs;
reset role;
select 'deleting still counted' as t, sum(size_bytes) from public.docs;
select public.doc_remove_row(:'d_small') as remove_after_deleting_expect_t;
select 'rows left' as t, count(*) from public.docs;
select 'parts cascade' as t, count(*) from public.doc_parts where doc_id = :'d_small';
