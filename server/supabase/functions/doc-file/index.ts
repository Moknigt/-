// Edge Function "doc-file" (verify JWT: ON). Gives ONE part of a PDF to a signed-in user. GET ?doc=<doc id>&part=<n>  (part defaults to 0).
// The decision is made by Postgres through the USER'S OWN token: the row in docs / doc_parts is visible only to who may see that PDF
// (teacher / admin = all ready PDFs, student = his class or every class). A hidden PDF answers 404, same as a missing one.
// The bytes are streamed from the private Appwrite bucket; the app joins the parts of a big PDF (see the doc-start answer: parts) and keeps the file on the phone.
import { createClient } from "npm:@supabase/supabase-js@2";
import { cfg, cors, downloadFile, isUuid, json } from "../_shared/appwrite.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "GET") return json({ error: "method_not_allowed" }, 405);
  try {
    const c = cfg();
    if (!c) return json({ error: "storage_not_configured" }, 503);
    const q = new URL(req.url).searchParams;
    const docId = q.get("doc"), idx = Number(q.get("part") ?? "0");
    if (!isUuid(docId) || !Number.isInteger(idx) || idx < 0) return json({ error: "bad_request" }, 400);

    const asUser = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } });
    const { data: u } = await asUser.auth.getUser();
    if (!u?.user) return json({ error: "not_signed_in" }, 401);

    const { data: d } = await asUser.from("docs").select("id,status").eq("id", docId).maybeSingle();     // row level security = the lock
    if (!d || d.status !== "ready") return json({ error: "not_found" }, 404);
    const { data: p } = await asUser.from("doc_parts").select("file_id,size_bytes").eq("doc_id", docId).eq("idx", idx).maybeSingle();
    if (!p) return json({ error: "not_found" }, 404);

    const r = await downloadFile(c, p.file_id as string);
    if (!r.ok || !r.body) { await r.body?.cancel(); return json({ error: r.status === 404 ? "no_file" : "download_failed" }, r.status === 404 ? 404 : 502); }
    return new Response(r.body, { status: 200, headers: {
      "Access-Control-Allow-Origin": "*", "Content-Type": "application/octet-stream",
      "Content-Length": String(p.size_bytes), "Cache-Control": "no-store",
    } });
  } catch (_e) {
    return json({ error: "server_error" }, 500);
  }
});
