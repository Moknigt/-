// Edge Function "doc-start" (verify JWT: ON). A teacher / admin announces ONE PDF before sending any byte.
// Body: {title, kind:"book"|"file", grade, sizeBytes}.  Answer: {docId, partBytes, chunkBytes, parts:[{idx, sizeBytes}]}  or  {error: <reason>} (+ maxBytes when too_large).
// The owner comes from the VERIFIED JWT, never from the body. The space (1.9 GB of the 2 GB Free plan, 1 GiB per PDF) is reserved in Postgres BEFORE the first chunk.
// Before reserving it cleans up this teacher's own dead uploads (older than 2 hours) and his half-finished deletes, so they stop counting.
import { createClient } from "npm:@supabase/supabase-js@2";
import { cfg, CHUNK_BYTES, cors, json, PART_BYTES, purgeDoc, REASON_STATUS } from "../_shared/appwrite.ts";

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
    const size = body?.sizeBytes;
    if (typeof body?.title !== "string") return json({ error: "bad_title" }, 400);
    if (typeof size !== "number" || !Number.isSafeInteger(size) || size <= 0) return json({ error: "bad_size" }, 400);
    const kind = body?.kind === "book" ? "book" : "file";
    const grade = typeof body?.grade === "string" ? body.grade : "";

    // his own dead uploads and unfinished deletes: remove them now (best effort, never blocks the new upload)
    const cutoff = new Date(Date.now() - 2 * 3600 * 1000).toISOString();
    const { data: stale } = await db.from("docs").select("id").eq("owner", uid)
      .or(`status.eq.deleting,and(status.eq.uploading,created_at.lt.${cutoff})`).limit(10);
    for (const s of stale ?? []) {
      try { await db.rpc("doc_mark_deleting", { p_doc: s.id, p_user: uid }); await purgeDoc(db, c, s.id as string); } catch (_e) { /* stays counted, retried next time */ }
    }

    const { data: r, error } = await db.rpc("doc_reserve", { p_owner: uid, p_title: body.title, p_kind: kind, p_grade: grade, p_size: size });
    if (error || !r) return json({ error: "server_error" }, 500);
    if (!r.ok) return json({ error: r.reason, ...(r.maxBytes ? { maxBytes: r.maxBytes } : {}) }, REASON_STATUS[r.reason as string] ?? 400);
    // the Appwrite file ids stay on the server: the app only needs the part numbers and sizes
    const parts = (r.parts as { idx: number; sizeBytes: number }[]).map((p) => ({ idx: p.idx, sizeBytes: p.sizeBytes }));
    return json({ docId: r.docId, partBytes: PART_BYTES, chunkBytes: CHUNK_BYTES, parts });
  } catch (_e) {
    return json({ error: "server_error" }, 500);   // nothing is logged: keys and file ids must never reach the logs
  }
});
