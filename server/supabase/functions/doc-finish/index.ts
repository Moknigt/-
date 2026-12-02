// Edge Function "doc-finish" (verify JWT: ON). The app calls it after the LAST piece of the LAST part, or to CANCEL.
// Body: {docId}  -> finish.   {docId, cancel:true} -> cancel (the Appwrite files and the row are removed, the space is given back).
// Finish: every part is looked up in Appwrite and its REAL size must equal the size reserved. Only then the PDF becomes 'ready' (visible to students).
// Answer: {ok:true}  or  {error:"incomplete", part:<idx>}  (the app sends that part again, then calls finish again).
import { createClient } from "npm:@supabase/supabase-js@2";
import { cfg, cors, fileSize, isUuid, json, purgeDoc } from "../_shared/appwrite.ts";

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
    const uid = u.user.id;
    const db = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

    const body = await req.json().catch(() => ({}));
    if (!isUuid(body?.docId)) return json({ error: "bad_doc" }, 400);
    const { data: d } = await db.from("docs").select("owner,status").eq("id", body.docId).maybeSingle();
    if (!d || d.owner !== uid || d.status !== "uploading") return json({ error: "missing" }, 404);

    if (body?.cancel === true) {
      await db.rpc("doc_mark_deleting", { p_doc: body.docId, p_user: uid });
      try { await purgeDoc(db, c, body.docId); } catch (_e) { return json({ error: "delete_failed" }, 502); }   // stays counted, removed by the next doc-start
      return json({ ok: true, cancelled: true });
    }

    const { data: parts } = await db.from("doc_parts").select("idx,file_id,size_bytes").eq("doc_id", body.docId).order("idx");
    for (const p of parts ?? []) {
      let real: number | null;
      try { real = await fileSize(c, p.file_id as string); } catch (_e) { return json({ error: "check_failed" }, 502); }
      if (real !== Number(p.size_bytes)) return json({ error: "incomplete", part: p.idx }, 409);
    }
    const { data: ok } = await db.rpc("doc_mark_ready", { p_doc: body.docId, p_owner: uid });
    return ok ? json({ ok: true }) : json({ error: "missing" }, 404);
  } catch (_e) {
    return json({ error: "server_error" }, 500);
  }
});
