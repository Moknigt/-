-- Release 124: bridge the teacher UI's student email to the server auth UUID.
-- Run once in Supabase SQL Editor AFTER 013_content_sync.sql.

create or replace function public.teacher_grant_email(p_email text, p_type text, p_target uuid, p_mode text)
returns uuid language plpgsql security definer set search_path = public, auth as $$
declare sid uuid;
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  select p.id into sid from public.profiles p join auth.users u on u.id = p.id
   where lower(u.email) = lower(trim(p_email)) and p.role = 'student' and p.active
   limit 1;
  if sid is null then raise exception 'student account not found or inactive' using errcode = 'P0002'; end if;
  return public.teacher_grant(sid, p_type, p_target, p_mode);
end $$;

create or replace function public.teacher_revoke_email(p_email text, p_type text, p_target uuid)
returns boolean language plpgsql security definer set search_path = public, auth as $$
declare sid uuid; gid uuid;
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  select p.id into sid from public.profiles p join auth.users u on u.id = p.id
   where lower(u.email) = lower(trim(p_email)) and p.role = 'student' limit 1;
  if sid is null then raise exception 'student account not found' using errcode = 'P0002'; end if;
  select g.id into gid from public.grants g
   where g.student = sid and g.target_type = p_type and g.target_id = p_target and g.revoked_at is null
   order by g.created_at desc limit 1;
  if gid is null then return false; end if;
  return public.teacher_revoke(gid);
end $$;

create or replace function public.teacher_list_grants_email(p_email text)
returns json language plpgsql stable security definer set search_path = public, auth as $$
declare sid uuid; result json;
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  select p.id into sid from public.profiles p join auth.users u on u.id = p.id
   where lower(u.email) = lower(trim(p_email)) and p.role = 'student' limit 1;
  if sid is null then raise exception 'student account not found' using errcode = 'P0002'; end if;
  select coalesce(json_agg(json_build_object('target_type',g.target_type,'target_id',g.target_id,'mode',g.mode,'created_at',g.created_at) order by g.created_at desc),'[]'::json)
    into result from public.grants g where g.student = sid and g.revoked_at is null;
  return result;
end $$;

grant execute on function public.teacher_grant_email(text,text,uuid,text),
  public.teacher_revoke_email(text,text,uuid), public.teacher_list_grants_email(text) to authenticated;
