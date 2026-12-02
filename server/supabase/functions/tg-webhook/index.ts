// Edge Function "tg-webhook" (deploy with --no-verify-jwt; Telegram calls it). The Telegram bot of the platform. It does ONE thing: sends the sign-up code.
// Telegram sends the secret you gave to setWebhook in the header X-Telegram-Bot-Api-Secret-Token; any call without it is refused.
// Flow: "/start <ref>" (the app opens t.me/<bot>?start=<ref>) -> tg_bind() remembers chat -> ref -> the bot asks the student to share HIS contact (button)
//       -> the contact is accepted ONLY if contact.user_id == the sender's own Telegram id (nobody can send another person's contact)
//       -> otp_claim(..., 'tg') accepts only if the contact's number == the number typed in the sign-up -> the code is sent in the same chat.
// Only a hash of the code is stored; the code is never logged. Telegram has no cap and no cost.
// Secrets: OTP_PEPPER (same as otp-verify), TELEGRAM_BOT_TOKEN, TELEGRAM_WEBHOOK_SECRET.
import { createClient } from "npm:@supabase/supabase-js@2";

const enc = new TextEncoder();
const hex = (b: ArrayBuffer) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
async function sha256Hex(s: string) { return hex(await crypto.subtle.digest("SHA-256", enc.encode(s))); }
function same(a: string, b: string) {          // compare without stopping at the first different character
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}
const newCode = () => String(crypto.getRandomValues(new Uint32Array(1))[0] % 1000000).padStart(6, "0");
const REF = /^[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{6}$/;   // the otp-start alphabet

// deno-lint-ignore no-explicit-any
async function send(chatId: number, text: string, markup?: any) {
  const token = Deno.env.get("TELEGRAM_BOT_TOKEN") ?? "";
  const r = await fetch(`https://api.telegram.org/bot${token}/sendMessage`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ chat_id: chatId, text, ...(markup ? { reply_markup: markup } : {}) }),
  }).catch(() => null);
  if (!r || !r.ok) console.error("telegram send failed", r?.status ?? "network");   // status only, never the text
}

const ASK_CONTACT = {
  keyboard: [[{ text: "📩 ابعت الكود / Send the code", request_contact: true }]],
  resize_keyboard: true,
  one_time_keyboard: true,
};
const NO_KEYBOARD = { remove_keyboard: true };

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("method_not_allowed", { status: 405 });
  const secret = Deno.env.get("TELEGRAM_WEBHOOK_SECRET") ?? "";
  const got = req.headers.get("x-telegram-bot-api-secret-token") ?? "";
  if (secret.length < 16 || !same(got, secret)) return new Response("forbidden", { status: 403 });

  try {
    const pepper = Deno.env.get("OTP_PEPPER") ?? "";
    if (pepper.length < 16) return new Response("ok", { status: 200 });
    const update = await req.json().catch(() => ({}));
    const m = update?.message;
    const chatId = m?.chat?.id;
    const fromId = m?.from?.id;
    // private chats only, and the chat must be the sender's own (in a private chat both ids are the same)
    if (!m || m.chat?.type !== "private" || typeof chatId !== "number" || typeof fromId !== "number" || chatId !== fromId) return new Response("ok", { status: 200 });
    const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

    if (m.contact) {
      // 1) it must be HIS OWN contact (a forwarded or typed-in contact of someone else has another user_id)
      if (m.contact.user_id !== fromId || typeof m.contact.phone_number !== "string") {
        await send(chatId, "اضغط زرار «ابعت الكود» اللي تحت بنفسك من حسابك انت، مش جهة اتصال لحد تاني.\nTap the Send the code button below yourself, from your own account.", ASK_CONTACT);
        return new Response("ok", { status: 200 });
      }
      // 2) which sign-up did this chat start?
      const { data: ref } = await db.rpc("tg_pending_get", { p_chat: chatId });
      if (typeof ref !== "string" || !REF.test(ref)) {
        await send(chatId, "افتح التطبيق واطلب الكود من جديد، وبعدين اضغط فتح تلجرام.\nOpen the app, ask for the code again, then tap Open Telegram.", NO_KEYBOARD);
        return new Response("ok", { status: 200 });
      }
      // 3) the number must be the one typed in the sign-up; the server makes the code and stores only its hash
      const code = newCode();
      const { data } = await db.rpc("otp_claim", { p_from: m.contact.phone_number, p_ref: ref, p_code_hash: await sha256Hex(`${pepper}:${code}`), p_channel: "tg" });
      if (data?.ok) {
        await db.rpc("tg_pending_clear", { p_chat: chatId });
        await send(chatId, `كود التحقق بتاعك في منصة الإبداع: ${code}\nصالح 10 دقايق. ارجع للتطبيق واكتبه.\nYour verification code: ${code}`, NO_KEYBOARD);
      } else if (data?.reason === "other_number") {
        await send(chatId, "الرقم ده مش هو الرقم اللي اتكتب في التسجيل. استخدم حساب تلجرام بنفس الرقم.\nThis is not the number typed in the sign-up. Use the Telegram account of that same number.", NO_KEYBOARD);
      } else {
        // unknown_ref / already / wrong_channel: the reference is no longer good
        await db.rpc("tg_pending_clear", { p_chat: chatId });
        await send(chatId, "الطلب ده خلص أو اتستخدم. افتح التطبيق واطلب الكود من جديد.\nThis request is finished. Open the app and ask for a new code.", NO_KEYBOARD);
      }
      return new Response("ok", { status: 200 });
    }

    const text = typeof m.text === "string" ? m.text.trim() : "";
    const start = text.match(/^\/start(?:@\w+)?(?:\s+(\S+))?$/);
    if (start) {
      const ref = (start[1] ?? "").toUpperCase();
      if (!REF.test(ref)) {
        await send(chatId, "أهلا! البوت ده بيبعت كود التسجيل في منصة الإبداع بس. افتح التطبيق واضغط فتح تلجرام.\nHi! This bot only sends the sign-up code of the platform. Open the app and tap Open Telegram.");
        return new Response("ok", { status: 200 });
      }
      const { data } = await db.rpc("tg_bind", { p_chat: chatId, p_ref: ref });
      if (data?.ok) await send(chatId, "اضغط زرار «ابعت الكود» اللي تحت وهيجيلك الكود هنا.\nTap the Send the code button below and your code will arrive here.", ASK_CONTACT);
      else await send(chatId, "الطلب ده خلص أو مش صح. افتح التطبيق واطلب الكود من جديد.\nThis request is finished or not valid. Open the app and ask for a new code.");
      return new Response("ok", { status: 200 });
    }
    // any other text: one short hint, nothing else (the bot does not chat)
    await send(chatId, "البوت ده بيبعت كود التسجيل بس. افتح التطبيق واضغط فتح تلجرام.\nThis bot only sends the sign-up code. Open the app and tap Open Telegram.");
  } catch (_e) { /* Telegram must always get 200, or it retries the same update */ }
  return new Response("ok", { status: 200 });
});
