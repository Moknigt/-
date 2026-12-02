-- STEP (release 130): STUDENT ACTIVATION. Run in Supabase: SQL Editor -> paste -> Run (after 001..015, once; safe to run again).
-- Rule: a student who signs up can NOT see or do anything (free or paid) until he is ACTIVATED. Two ways:
--   1) the teacher switches him on (teacher_set_activation_email), or
--   2) the teacher gives him HIS code and he types it in the app's Settings (activate_with_code).
-- Each student has his own code. A code works ONCE (for that student only); a new code replaces the old one.
-- This has nothing to do with payment: a paid lesson still needs a grant (001 / 014) on top of the activation.
-- NOTE: `profiles.active` keeps its old meaning (account removed / disabled). Activation is a separate column: `activated`.
-- Students who already exist become NOT activated here (same as the app's local default). To keep old students working, run once:
--   update public.profiles set activated = true where role = 'student';

alter table public.profiles add column if not exists activated boolean not null default false;
alter table public.profiles add column if not exists act_fails integer not null default 0;
alter table public.profiles add column if not exists act_last timestamptz;
update public.profiles set activated = true where role <> 'student';        -- teachers and admins are never locked

-- ---------- the codes (a student must NOT be able to read his own code, so it is not a column of profiles) ----------
create table if not exists public.activation_codes (
  student uuid primary key references public.profiles(id) on delete cascade,
  code text not null unique,
  created_by uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  used_at timestamptz
);
alter table public.activation_codes enable row level security;     -- no policy at all: only the functions below touch it
revoke all on public.activation_codes from anon, authenticated;

-- ---------- the helper every lock uses ----------
create or replace function public.is_activated() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select p.role <> 'student' or p.activated from public.profiles p where p.id = auth.uid()), false)
$$;
grant execute on function public.is_activated() to authenticated;

-- A student cannot change `activated` with a direct API call (the app only ever updates full_name / phone anyway).
-- The functions below set a transaction flag first; the SQL Editor and the service role have auth.uid() null and pass too.
create or replace function public.profiles_activated_guard() returns trigger
language plpgsql set search_path = public as $$
begin
  if new.activated is distinct from old.activated and auth.uid() is not null
     and coalesce(current_setting('nexora.act_ok', true), '') <> '1' then
    raise exception 'activation is changed by the teacher only' using errcode = '42501';
  end if;
  return new;
end $$;
drop trigger if exists profiles_activated_guard on public.profiles;
create trigger profiles_activated_guard before update of activated on public.profiles
  for each row execute function public.profiles_activated_guard();

-- ---------- teacher: switch a student on / off (by email, like the grant functions of 014) ----------
create or replace function public.teacher_set_activation_email(p_email text, p_on boolean) returns boolean
language plpgsql security definer set search_path = public as $$
declare sid uuid;
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  select id into sid from public.profiles
   where role = 'student' and lower(email) = lower(trim(coalesce(p_email, ''))) and removed_at is null;
  if sid is null then return false; end if;
  perform set_config('nexora.act_ok', '1', true);
  update public.profiles set activated = coalesce(p_on, false), act_fails = 0, act_last = null where id = sid;
  return true;
end $$;

-- ---------- teacher: the student's own code (made the first time; p_regen = true makes a NEW one and the old one stops working) ----------
create or replace function public.teacher_student_code_email(p_email text, p_regen boolean default false) returns text
language plpgsql security definer set search_path = public as $$
declare
  sid uuid; cur public.activation_codes; c text; i int; b bytea;
  alpha constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';   -- 32 letters / digits, no 0 O 1 I
  idx int[] := array[0,1,2,3,4,5,9,10,11,12];                  -- bytes 6 and 8 of a uuid carry fixed version bits: skipped
begin
  if not public.is_staff() then raise exception 'teachers only' using errcode = '42501'; end if;
  select id into sid from public.profiles
   where role = 'student' and lower(email) = lower(trim(coalesce(p_email, ''))) and removed_at is null;
  if sid is null then raise exception 'student account not found' using errcode = 'P0002'; end if;
  select * into cur from public.activation_codes where student = sid;
  if found and cur.used_at is null and not coalesce(p_regen, false) then return cur.code; end if;   -- still unused: show the same one
  loop
    c := '';
    b := decode(replace(gen_random_uuid()::text, '-', ''), 'hex');   -- 16 random bytes; 256 mod 32 = 0 so no bias
    for i in 1..10 loop c := c || substr(alpha, 1 + (get_byte(b, idx[i]) % 32), 1); end loop;
    exit when not exists (select 1 from public.activation_codes where code = c);
  end loop;
  insert into public.activation_codes(student, code, created_by) values (sid, c, auth.uid())
  on conflict (student) do update set code = excluded.code, created_by = excluded.created_by, created_at = now(), used_at = null;
  return c;
end $$;

-- ---------- student: types his code. Answer: {ok:true} or {ok:false, reason:'code' | 'locked'} (a wrong code is an ANSWER so the counter is saved) ----------
-- 5 wrong tries lock the attempts for 1 hour.
create or replace function public.activate_with_code(p_code text) returns json
language plpgsql security definer set search_path = public as $$
declare me public.profiles; raw text; fails int; ac public.activation_codes;
begin
  if auth.uid() is null then raise exception 'not signed in' using errcode = '42501'; end if;
  select * into me from public.profiles where id = auth.uid() for update;
  if not found or me.role <> 'student' or me.removed_at is not null or not me.active then
    raise exception 'student account only' using errcode = '42501';
  end if;
  if me.activated then return json_build_object('ok', true); end if;
  fails := case when me.act_last is null or me.act_last < now() - interval '1 hour' then 0 else me.act_fails end;
  if fails >= 5 then return json_build_object('ok', false, 'reason', 'locked'); end if;
  raw := upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
  select * into ac from public.activation_codes where student = me.id and used_at is null and code = raw for update;
  if raw = '' or not found then
    update public.profiles set act_fails = fails + 1, act_last = now() where id = me.id;
    return json_build_object('ok', false, 'reason', 'code');
  end if;
  update public.activation_codes set used_at = now() where student = me.id;
  perform set_config('nexora.act_ok', '1', true);
  update public.profiles set activated = true, act_fails = 0, act_last = null where id = me.id;
  return json_build_object('ok', true);
end $$;

-- ---------- student: the app asks "am I activated?" ----------
create or replace function public.my_activation() returns boolean
language sql stable security definer set search_path = public as $$
  select public.is_activated()
$$;

revoke execute on function public.teacher_set_activation_email(text, boolean), public.teacher_student_code_email(text, boolean),
  public.activate_with_code(text), public.my_activation() from public, anon;
grant execute on function public.teacher_set_activation_email(text, boolean), public.teacher_student_code_email(text, boolean),
  public.activate_with_code(text), public.my_activation() to authenticated;

-- ---------- THE LOCK: a student who is not activated gets nothing (013 policies + can_view_lesson + 011 PDFs, each with `is_activated()` added) ----------
create or replace function public.can_view_lesson(p_lesson uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.lessons l
    left join public.chapters c on c.id = l.chapter_id
    where l.id = p_lesson and (
      l.owner = auth.uid() or public.is_role('admin')
      or (public.is_role('student') and public.is_activated() and l.published
          and (l.grade = '' or l.grade = public.my_grade())
          and (
            (l.price = 0 and coalesce(c.price,0) = 0)
            or exists (select 1 from public.grants g
                        where g.student = auth.uid() and g.revoked_at is null
                          and ((g.target_type = 'lesson'  and g.target_id = l.id)
                            or (g.target_type = 'chapter' and g.target_id = l.chapter_id)))
      ))
    )
  )
$$;

drop policy if exists chapters_read on public.chapters;
create policy chapters_read on public.chapters for select to authenticated
  using (public.is_staff() or (public.is_activated() and (grade = '' or grade = public.my_grade())));

drop policy if exists lessons_read on public.lessons;
create policy lessons_read on public.lessons for select to authenticated
  using (owner = auth.uid() or public.is_role('admin')
         or (published and (public.is_staff() or (public.is_activated() and (grade = '' or grade = public.my_grade())))));

drop policy if exists docs_read on public.docs;
create policy docs_read on public.docs for select to authenticated using (
  owner = auth.uid() or public.is_role('admin')
  or (status = 'ready' and (
        public.is_staff()
        or (public.is_role('student') and public.is_activated()
            and (grade = '' or grade = (select p.grade from public.profiles p where p.id = auth.uid())))
  ))
);
