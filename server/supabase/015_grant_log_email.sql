-- Release 128: expose the permanent server grant history to the teacher UI by student email.
-- Run once in Supabase SQL Editor AFTER 014_grants_sync.sql.
-- This is read-only: the existing append-only grant_log remains the source of truth.

create or replace function public.teacher_list_grant_log_email(p_email text)
returns json language plpgsql stable security definer set search_path = public, auth as $$
declare sid uuid; result json;
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;

  select p.id into sid
    from public.profiles p
    join auth.users u on u.id = p.id
   where lower(u.email) = lower(trim(p_email))
     and p.role = 'student'
   limit 1;
  if sid is null then raise exception 'student account not found' using errcode = 'P0002'; end if;

  select coalesce(json_agg(row_to_json(x) order by x.at desc), '[]'::json)
    into result
    from (
      select gl.target_type, gl.target_id, gl.mode, gl.action, gl.at,
             case when gl.by_user is null then 'online'
                  else coalesce(nullif(actor.full_name, ''), au.email, gl.by_user::text)
              end as by_label
        from public.grant_log gl
        left join public.profiles actor on actor.id = gl.by_user
        left join auth.users au on au.id = gl.by_user
       where gl.student = sid
       order by gl.at desc
       limit 5000
    ) x;
  return result;
end $$;

revoke all on function public.teacher_list_grant_log_email(text) from public, anon;
grant execute on function public.teacher_list_grant_log_email(text) to authenticated;
