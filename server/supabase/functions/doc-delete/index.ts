// Edge Function "doc-delete" (verify JWT: ON). Body: {docId}. The owner teacher (or the admin) removes one PDF.
// Order: (1) the row is marked 'deleting' (still counted, hidden from students)  (2) every Appwrite part is deleted  (3) only then the row goes and the space is free.
// If Appwrite refuses at step 2 the answer is {error:"delete_failed"}; the row stays 'deleting' and counted, and the next doc-start / doc-delete of the same user retries.
import { createClient } from "npm:@supabase/supabase-js@2";
import { cfg, cors, isUuid, json, purgeDoc } from "../_shared/appwrite.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  try {
    const c = cfg();
    if (!c) return json({ error: "storage_not_configured" }, 503);
    const url = Deno.env.get("SUPABASE_URL")!;
    const asUser = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } });
    const { data: u } = await asUser.auth.getUser();
    if (!u?.user) return json({ error: "not_signed_in" }, 401);
    const db = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

    const body = await req.json().catch(() => ({}));
    if (!isUuid(body?.docId)) return json({ error: "bad_doc" }, 400);
    const { data: ok } = await db.rpc("doc_mark_deleting", { p_doc: body.docId, p_user: u.user.id });   // owner or admin only
    if (ok !== true) return json({ error: "missing" }, 404);                                          // a stranger gets the same answer as a missing PDF
    try { await purgeDoc(db, c, body.docId); } catch (_e) { return json({ error: "delete_failed" }, 502); }
    return json({ ok: true });
  } catch (_e) {
    return json({ error: "server_error" }, 500);
  }
});
