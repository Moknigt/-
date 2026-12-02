# Phone check on Telegram - the student taps "Send the code" in the bot (release 96: WhatsApp removed)

How it works (Telegram costs nothing and has no monthly cap):
1. The student types his number and taps sign-up. The app asks `otp-start` for a short reference.
2. The app opens the bot (`tg://resolve?domain=<bot>&start=<ref>`, the t.me page when no handler answers). The student taps Start, then the button "Send the code" (a request_contact button: the only way a bot gets a phone number).
3. Telegram calls `tg-webhook`. The server accepts ONLY his own contact (`contact.user_id` must equal his Telegram id) and ONLY when the number equals the number typed in the sign-up, then answers in the same chat with a 6-digit code.
4. The student comes back to the app, types the code, `otp-verify` checks it, and the account is made.
Nothing secret is inside the app; only a hash of the code is stored. A student whose phone has no Telegram sees "install Telegram" (store link) and taps "new code" after installing it.

## 1. Supabase SQL (once, in this order, in the SQL Editor)
`007_phone_otp.sql`, `008_otp_channel.sql`, `009_tg_pending.sql`, then **`010_remove_whatsapp.sql`** (release 96: keeps only the Telegram channel, deletes the WhatsApp counter table and the `wa_monthly_limit` setting). If 007-009 were run already, run only 010. All of them are safe to re-run.

## 2. Create the bot
In Telegram open @BotFather -> `/newbot` -> choose a name and a username that ends with `bot` (5 to 32 letters, digits or `_`). Copy the **token** it gives you (secret: anyone with it controls the bot).

## 3. Supabase secrets (Project settings -> Edge Functions -> Secrets, or `supabase secrets set ...`)
- `TELEGRAM_BOT_TOKEN` = the token from BotFather (secret)
- `TELEGRAM_BOT_USERNAME` = the bot username WITHOUT the `@` (`otp-start` sends it to the apps)
- `TELEGRAM_WEBHOOK_SECRET` = a long random text, 16 to 64 characters, only letters, digits, `_` and `-` (Telegram allows nothing else)
- `OTP_PEPPER` = long random text, at least 16 characters (secret; the same one `tg-webhook` and `otp-verify` use)
The old WhatsApp secrets (`WHATSAPP_TOKEN`, `WHATSAPP_PHONE_ID`, `WHATSAPP_BUSINESS_NUMBER`, `WHATSAPP_VERIFY_TOKEN`, `WHATSAPP_APP_SECRET`) are not used any more: delete them if you saved them (`supabase secrets unset WHATSAPP_TOKEN ...`).

## 4. Deploy (all WITHOUT jwt check: the user has no account yet / Telegram has no token)
`supabase functions deploy otp-start --no-verify-jwt`
`supabase functions deploy otp-verify --no-verify-jwt`
`supabase functions deploy tg-webhook --no-verify-jwt`
If `wa-webhook` was deployed before, remove it: `supabase functions delete wa-webhook` (and delete the webhook / app in Meta if you made one).

## 5. Webhook (once, after the deploy; replace the three values; do not paste the token anywhere public)
`curl "https://api.telegram.org/bot<TELEGRAM_BOT_TOKEN>/setWebhook" -d "url=https://<your-project>.supabase.co/functions/v1/tg-webhook" -d "secret_token=<TELEGRAM_WEBHOOK_SECRET>" -d "allowed_updates=[\"message\"]"`
Check it: `curl "https://api.telegram.org/bot<TELEGRAM_BOT_TOKEN>/getWebhookInfo"` (url set, no `last_error_message`). `setWebhook` answers ok even when the function is not deployed, so test the bot by hand first (section 6).

## 6. Test the bot by hand, before the apps (SQL Editor, replace the phone with your own, e.g. 01012345678)
`select public.otp_start('01012345678', 'ABC234', '', 'tg');` -> `{"ok": true}`. Then in Telegram open `https://t.me/<bot username>?start=ABC234` -> Start -> tap the Send the code button -> the code arrives in the chat. Check it with `select code_hash is not null as sent from public.phone_otps where ref = 'ABC234';` (true).
Also try: a contact of ANOTHER person (the bot must refuse and ask for your own), your contact when the SQL phone was a different number (must say not the same number), an old or made-up reference (must say the request is finished).

## 7. Tests with real phones (each one: sign-up as a student, type the code, the account is made)
1. Telegram installed, same number in Telegram and in the sign-up: Telegram opens, Start, tap Send the code, the code arrives, type it.
2. Telegram NOT installed: the sheet says Telegram is needed and shows "Install Telegram"; after installing, "new code" opens the bot.
3. Telegram installed but its account has ANOTHER number: the bot says it is not the typed number. The student must fix the typed number or use the phone that has that Telegram account.
4. Wrong code 5 times -> locked; code older than 10 minutes -> expired; "new code" before the minute is over -> "wait a moment".
Test it on Android, iPhone and Windows.

## 8. The gate (later)
Until all three apps are tested, leave `app_settings.require_phone_otp = 'false'`. When they are ready:
`update public.app_settings set value = 'true' where key = 'require_phone_otp';`
Then the server refuses any sign-up that has a phone but no verified token. (A sign-up sent with NO phone at all is not refused; admin accounts have none.)

Known limit: a student whose Telegram account has a different number than the one typed in the sign-up cannot get the code (he fixes the number, or uses the phone that has that Telegram account).
