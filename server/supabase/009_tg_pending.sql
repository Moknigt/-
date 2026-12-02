-- STEP 2a (Telegram bot): the bot must remember "this Telegram chat started with this reference", because the contact message the student sends
-- later has NO reference inside it. Run ONCE in Supabase: SQL Editor -> paste -> Run (after 008). Safe to re-run.
-- Flow: app opens t.me/<bot>?start=<ref> -> bot gets "/start <ref>" -> tg_bind() checks the ref is a real, fresh, Telegram-channel ref and remembers chat -> ref
--       -> bot asks for the student's contact -> contact arrives (own contact only) -> tg_pending_get() -> otp_claim(..., 'tg') -> code is sent in this chat.

create table if not exists public.tg_pending (
  chat_id bigint primary key,                 -- the private Telegram chat (= the Telegram user id in a private chat)
  ref text not null,
  created_at timestamptz not null default now()
);
alter table public.tg_pending enable row level security;
revoke all on public.tg_pending from anon, authenticated;

-- /start <ref>: accepted only for a reference that otp_start made for channel 'tg', still waiting for its code, not expired.
-- One row per chat: a new /start replaces the old one. Old rows (> 1 day) are cleaned here.
create or replace function public.tg_bind(p_chat bigint, p_ref text) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  delete from public.tg_pending where created_at < now() - interval '1 day';
  if not exists (select 1 from public.phone_otps
                  where ref = p_ref and channel = 'tg' and verified_at is null and code_hash is null and expires_at > now()) then
    return jsonb_build_object('ok', false, 'reason', 'unknown_ref');
  end if;
  insert into public.tg_pending(chat_id, ref, created_at) values (p_chat, p_ref, now())
  on conflict (chat_id) do update set ref = excluded.ref, created_at = excluded.created_at;
  return jsonb_build_object('ok', true);
end $$;

-- the contact arrived: which reference did this chat start with? (fresh = 10 minutes, same as the reference itself)
create or replace function public.tg_pending_get(p_chat bigint) returns text
language sql security definer set search_path = public as $$
  select ref from public.tg_pending where chat_id = p_chat and created_at > now() - interval '10 minutes'
$$;

create or replace function public.tg_pending_clear(p_chat bigint) returns void
language sql security definer set search_path = public as $$
  delete from public.tg_pending where chat_id = p_chat
$$;

revoke execute on function public.tg_bind(bigint, text), public.tg_pending_get(bigint), public.tg_pending_clear(bigint) from public, anon, authenticated;
grant execute on function public.tg_bind(bigint, text), public.tg_pending_get(bigint), public.tg_pending_clear(bigint) to service_role;
