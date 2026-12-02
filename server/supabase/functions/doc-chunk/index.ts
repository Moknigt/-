// Edge Function "doc-chunk" (verify JWT: ON). The teacher's app sends ONE piece of a PDF part.
// Request: POST, body = the raw bytes (application/octet-stream), headers  x-doc-id: <doc id>,  x-part: <part number>,  x-offset: <byte offset INSIDE that part>.
// Every piece is exactly chunkBytes (5 MiB) long, except the last piece of a part; pieces are sent in order. Answer: {ok:true, done:<this part is complete>}.
// Only the owner of a doc that is still 'uploading' can send pieces. The bytes go straight to the private Appwrite bucket with the secret key.
import { createClient } from "npm:@supabase/supabase-js@2";
import { cfg, CHUNK_BYTES, cors, isUuid, json, putChunk } from "../_shared/appwrite.ts";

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

    const docId = req.headers.get("x-doc-id"), idx = Number(req.headers.get("x-part")), offset = Number(req.headers.get("x-offset"));
    if (!isUuid(docId)) return json({ error: "bad_doc" }, 400);
    if (!Number.isInteger(idx) || idx < 0 || !Number.isInteger(offset) || offset < 0) return json({ error: "bad_range" }, 400);

    // the doc must be HIS and still uploading (a stranger gets the same answer as a missing one)
    const { data: d } = await db.from("docs").select("owner,status").eq("id", docId).maybeSingle();
    if (!d || d.owner !== u.user.id || d.status !== "uploading") return json({ error: "missing" }, 404);
    const { data: p } = await db.from("doc_parts").select("file_id,size_bytes").eq("doc_id", docId).eq("idx", idx).maybeSingle();
    if (!p) return json({ error: "missing" }, 404);

    const declared = Number(req.headers.get("content-length"));
    if (Number.isFinite(declared) && declared > CHUNK_BYTES) return json({ error: "chunk_too_big", chunkBytes: CHUNK_BYTES }, 413);
    const bytes = new Uint8Array(await req.arrayBuffer());
    const total = Number(p.size_bytes);
    const end = offset + bytes.length;
    const last = end === total;
    // Appwrite works out the chunk number from the offset, so the pieces must have ONE fixed size (the last one may be shorter)
    if (bytes.length === 0 || bytes.length > CHUNK_BYTES || end > total || offset % CHUNK_BYTES !== 0 || (!last && bytes.length !== CHUNK_BYTES)) {
      return json({ error: "bad_range", chunkBytes: CHUNK_BYTES }, 400);
    }
    const r = await putChunk(c, p.file_id as string, bytes, offset, total);
    await r.body?.cancel();
    if (!r.ok) return json({ error: "upload_failed" }, 502);    // the app may send the same piece again
    return json({ ok: true, done: last });
  } catch (_e) {
    return json({ error: "server_error" }, 500);
  }
});
