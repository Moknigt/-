-- STEP 4 (PDF files on Appwrite): the table of PDFs + the space rule. Run AFTER 001_accounts.sql (independent of 002 / 003 / the OTP files).
-- Run in Supabase: SQL Editor -> paste -> Run.  Then deploy the five Edge Functions doc-start, doc-chunk, doc-finish, doc-file, doc-delete (APPWRITE_SETUP.md).
--
-- WHAT LIVES WHERE: the PDF bytes live in ONE private Appwrite bucket (Free plan = 2 GB in total, 50 MB per file).
--   * a PDF bigger than 45 MiB is cut into PARTS of 45 MiB (doc_parts); the app joins them back after the download.
--   * the apps never know the Appwrite key, bucket or file ids' meaning: they only talk to the Edge Functions and READ docs / doc_parts.
--   * who may see a PDF is decided HERE (row level security), the same way 001 decides for lessons:
--       teacher / admin = every ready PDF;  student = ready PDFs of HIS class (docs.grade = profiles.grade) or of every class (docs.grade = '');  nobody else.
--   * the space rule (1.9 GB of the 2 GB, 1 GiB per PDF) is counted here BEFORE any upload starts. A row keeps counting until the Appwrite files are confirmed deleted.
-- Every function below is service_role only (the Edge Functions).

create or replace function public.doc_cap_bytes()  returns bigint language sql immutable as $$ select 1900000000::bigint $$;    -- 1.9 GB of the 2 GB Free plan
create or replace function public.doc_max_bytes()  returns bigint language sql immutable as $$ select 1073741824::bigint $$;    -- 1 GiB per PDF
create or replace function public.doc_part_bytes() returns bigint language sql immutable as $$ select 47185920::bigint $$;      -- 45 MiB per Appwrite file (limit is 50 MB)

create table if not exists public.docs (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null references public.profiles(id),
  title text not null check (length(btrim(title)) between 1 and 200),
  kind text not null default 'file' check (kind in ('book','file')),
  grade text not null default '' check (length(grade) <= 80),       -- one of the app's classes, '' = every class
  size_bytes bigint not null check (size_bytes > 0),
  parts int not null check (parts between 1 and 30),
  status text not null default 'uploading' check (status in ('uploading','ready','deleting')),
  created_at timestamptz not null default now(),
  ready_at timestamptz
);
create index if not exists docs_status_idx on public.docs(status, created_at);

create table if not exists public.doc_parts (
  doc_id uuid not null references public.docs(id) on delete cascade,
  idx int not null check (idx >= 0),
  file_id text not null,                      -- the Appwrite file id: d<doc id without dashes>p<idx>  (36 characters at most)
  size_bytes bigint not null check (size_bytes > 0),
  primary key (doc_id, idx)
);

-- ---------- reserve: checks the teacher, the sizes and the free space, creates the rows. Atomic (one advisory lock for the whole bucket). ----------
create or replace function public.doc_reserve(p_owner uuid, p_title text, p_kind text, p_grade text, p_size bigint) returns json
language plpgsql security definer set search_path = public as $$
declare used bigint; n int; pb bigint := public.doc_part_bytes(); d uuid; plist json;
begin
  perform pg_advisory_xact_lock(hashtextextended('appwrite-docs', 0));
  if not exists (select 1 from public.profiles where id = p_owner and role in ('teacher','admin') and active) then
    return json_build_object('ok', false, 'reason', 'teachers_only'); end if;
  if coalesce(length(btrim(p_title)), 0) not between 1 and 200 then return json_build_object('ok', false, 'reason', 'bad_title'); end if;
  if p_kind is null or p_kind not in ('book','file') then return json_build_object('ok', false, 'reason', 'bad_kind'); end if;
  if length(coalesce(p_grade, '')) > 80 then return json_build_object('ok', false, 'reason', 'bad_grade'); end if;
  if p_size is null or p_size <= 0 then return json_build_object('ok', false, 'reason', 'bad_size'); end if;
  if p_size > public.doc_max_bytes() then return json_build_object('ok', false, 'reason', 'too_large', 'maxBytes', public.doc_max_bytes()); end if;
  select coalesce(sum(size_bytes), 0) into used from public.docs;           -- every status counts
  if used + p_size > public.doc_cap_bytes() then return json_build_object('ok', false, 'reason', 'storage_full'); end if;
  n := ceil(p_size::numeric / pb)::int;
  insert into public.docs(owner, title, kind, grade, size_bytes, parts)
  values (p_owner, btrim(p_title), p_kind, coalesce(p_grade, ''), p_size, n) returning id into d;
  insert into public.doc_parts(doc_id, idx, file_id, size_bytes)
  select d, i - 1, 'd' || replace(d::text, '-', '') || 'p' || (i - 1),
         case when i < n then pb else p_size - (n - 1) * pb end
    from generate_series(1, n) i;
  select json_agg(json_build_object('idx', idx, 'fileId', file_id, 'sizeBytes', size_bytes) order by idx) into plist
    from public.doc_parts where doc_id = d;
  return json_build_object('ok', true, 'docId', d, 'parts', plist);
end $$;

-- ready: only the owner, only from 'uploading'. The Edge Function has already checked every part in Appwrite.
create or replace function public.doc_mark_ready(p_doc uuid, p_owner uuid) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  update public.docs set status = 'ready', ready_at = now() where id = p_doc and owner = p_owner and status = 'uploading';
  return found;
end $$;

-- delete: step 1 marks 'deleting' (still counted), step 2 (doc_remove_row) runs only after Appwrite confirmed the files are gone.
create or replace function public.doc_mark_deleting(p_doc uuid, p_user uuid) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  update public.docs set status = 'deleting'
   where id = p_doc and (owner = p_user or exists (select 1 from public.profiles where id = p_user and role = 'admin' and active));
  return found;
end $$;
create or replace function public.doc_remove_row(p_doc uuid) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  delete from public.docs where id = p_doc and status = 'deleting';
  return found;
end $$;

-- the numbers for a Storage screen later (teacher / admin only)
create or replace function public.doc_usage() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  return json_build_object('usedBytes', (select coalesce(sum(size_bytes), 0) from public.docs),
                           'capBytes', public.doc_cap_bytes(), 'maxFileBytes', public.doc_max_bytes());
end $$;

-- ---------- row level security ----------
alter table public.docs enable row level security;
alter table public.doc_parts enable row level security;

drop policy if exists docs_read on public.docs;
create policy docs_read on public.docs for select to authenticated using (
  owner = auth.uid() or public.is_role('admin')
  or (status = 'ready' and (
        public.is_staff()
        or (public.is_role('student') and (grade = '' or grade = (select p.grade from public.profiles p where p.id = auth.uid())))
  ))
);
drop policy if exists doc_parts_read on public.doc_parts;
create policy doc_parts_read on public.doc_parts for select to authenticated
  using (exists (select 1 from public.docs d where d.id = doc_id));       -- visible exactly when the PDF itself is visible

-- the apps only READ. Every write goes through the functions above (service_role).
revoke all on public.docs, public.doc_parts from anon, authenticated;
grant select on public.docs, public.doc_parts to authenticated;

revoke all on function public.doc_reserve(uuid,text,text,text,bigint), public.doc_mark_ready(uuid,uuid), public.doc_mark_deleting(uuid,uuid),
  public.doc_remove_row(uuid) from public, anon, authenticated;
grant execute on function public.doc_reserve(uuid,text,text,text,bigint), public.doc_mark_ready(uuid,uuid), public.doc_mark_deleting(uuid,uuid),
  public.doc_remove_row(uuid) to service_role;
grant execute on function public.doc_usage() to authenticated;
