-- RELEASE 96: WhatsApp is removed. The sign-up code goes through Telegram only.
-- Run ONCE in Supabase: SQL Editor -> paste -> Run (after 009). Safe to re-run.
-- What it does: rebuilds otp_start / otp_claim for channel 'tg' only (same limits: 55 s between requests, 5 per hour per phone, 20 per hour per IP,
-- same checks in otp_claim), deletes the old WhatsApp rows, the monthly counter table, the cap setting and the two helper functions.
-- Nothing else is touched (phone_otps, tg_pending, otp_check, handle_new_user stay as they are).

delete from public.phone_otps where channel <> 'tg';     -- only unfinished sign-up codes (they live 10 minutes)

alter table public.phone_otps drop constraint if exists phone_otps_channel_chk;
alter table public.phone_otps alter column channel set default 'tg';
alter table public.phone_otps add constraint phone_otps_channel_chk check (channel = 'tg');

drop function if exists public.otp_start(text, text, text, text);
create or replace function public.otp_start(p_phone text, p_ref text, p_ip text, p_channel text default 'tg') returns jsonb
language plpgsql security definer set search_path = public as $$
declare n text := public.norm_phone(p_phone);
begin
  if p_channel <> 'tg' then return jsonb_build_object('ok', false, 'reason', 'bad_channel'); end if;
  if n !~ '^[1-9][0-9]{7,14}$' then return jsonb_build_object('ok', false, 'reason', 'bad_phone'); end if;
  delete from public.phone_otps where created_at < now() - interval '1 day';
  if exists (select 1 from public.phone_otps where phone = n and created_at > now() - interval '55 seconds') then
    return jsonb_build_object('ok', false, 'reason', 'too_soon');
  end if;
  if (select count(*) from public.phone_otps where phone = n and created_at > now() - interval '1 hour') >= 5
     or (p_ip <> '' and (select count(*) from public.phone_otps where ip = p_ip and created_at > now() - interval '1 hour') >= 20) then
    return jsonb_build_object('ok', false, 'reason', 'limit');
  end if;
  insert into public.phone_otps(phone, ref, ip, channel, expires_at) values (n, p_ref, coalesce(p_ip, ''), 'tg', now() + interval '10 minutes');
  return jsonb_build_object('ok', true);
end $$;

drop function if exists public.otp_claim(text, text, text, text);
create or replace function public.otp_claim(p_from text, p_ref text, p_code_hash text, p_channel text default 'tg') returns jsonb
language plpgsql security definer set search_path = public as $$
declare r public.phone_otps;
begin
  select * into r from public.phone_otps where ref = p_ref and verified_at is null and expires_at > now() order by id desc limit 1 for update;
  if not found then return jsonb_build_object('ok', false, 'reason', 'unknown_ref'); end if;
  if r.channel <> p_channel then return jsonb_build_object('ok', false, 'reason', 'wrong_channel'); end if;
  if r.phone <> public.norm_phone(p_from) then return jsonb_build_object('ok', false, 'reason', 'other_number'); end if;
  if r.code_hash is not null then return jsonb_build_object('ok', false, 'reason', 'already'); end if;
  update public.phone_otps set code_hash = p_code_hash, expires_at = now() + interval '10 minutes' where id = r.id;
  return jsonb_build_object('ok', true);
end $$;

revoke execute on function public.otp_start(text, text, text, text), public.otp_claim(text, text, text, text) from public, anon, authenticated;
grant execute on function public.otp_start(text, text, text, text), public.otp_claim(text, text, text, text) to service_role;

drop function if exists public.otp_wa_limit();
drop function if exists public.otp_wa_month();
drop table if exists public.otp_wa_usage;
delete from public.app_settings where key = 'wa_monthly_limit';
