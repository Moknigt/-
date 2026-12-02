// Shared helpers for the 5 PDF functions (doc-start, doc-chunk, doc-finish, doc-file, doc-delete). Appwrite REST, no library.
// The Appwrite key exists ONLY as the Edge Function secret APPWRITE_API_KEY (scopes files.read + files.write). Nothing here logs a URL, key or file id.
// Secret: APPWRITE_API_KEY (the ONLY secret). Endpoint, project id and bucket id are not secret: they default to the owner's project below
// and can be overridden by the optional secrets APPWRITE_ENDPOINT / APPWRITE_PROJECT_ID / APPWRITE_BUCKET_ID (see APPWRITE_SETUP.md).
export const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-doc-id, x-part, x-offset, x-part-size", "Content-Type": "application/json" };
export const json = (o: unknown, status = 200) => new Response(JSON.stringify(o), { status, headers: cors });
export const isUuid = (s: unknown): s is string => typeof s === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s);

export const PART_BYTES = 47185920;          // 45 MiB, same as doc_part_bytes() in 011_docs.sql
export const CHUNK_BYTES = 5 * 1024 * 1024;  // one request to doc-chunk carries at most 5 MiB (the app cuts the part in pieces of this size)

export type Cfg = { endpoint: string; project: string; bucket: string; key: string };
export function cfg(): Cfg | null {
  const endpoint = (Deno.env.get("APPWRITE_ENDPOINT") ?? "https://fra.cloud.appwrite.io/v1").replace(/\/+$/, "");
  const project = Deno.env.get("APPWRITE_PROJECT_ID") ?? "6b096c9600062f871703", bucket = Deno.env.get("APPWRITE_BUCKET_ID") ?? "6b09728d000a11799c40";
  const key = Deno.env.get("APPWRITE_API_KEY") ?? "";
  return endpoint && project && bucket && key ? { endpoint, project, bucket, key } : null;
}
const base = (c: Cfg) => ({ "X-Appwrite-Project": c.project, "X-Appwrite-Key": c.key });
const fileUrl = (c: Cfg, id: string, tail = "") => `${c.endpoint}/storage/buckets/${encodeURIComponent(c.bucket)}/files/${encodeURIComponent(id)}${tail}`;

// Appwrite chunked upload: every chunk is a multipart POST with a Content-Range header; the FIRST chunk carries fileId in the form,
// the next chunks carry the same id in the X-Appwrite-ID header. The last chunk makes the file complete.
export async function putChunk(c: Cfg, fileId: string, bytes: Uint8Array, offset: number, total: number): Promise<Response> {
  const form = new FormData();
  form.append("fileId", fileId);
  form.append("file", new Blob([bytes as unknown as BlobPart], { type: "application/octet-stream" }), "part.bin");
  const headers: Record<string, string> = { ...base(c), "Content-Range": `bytes ${offset}-${offset + bytes.length - 1}/${total}` };
  if (offset > 0) headers["X-Appwrite-ID"] = fileId;
  return fetch(`${c.endpoint}/storage/buckets/${encodeURIComponent(c.bucket)}/files`, { method: "POST", headers, body: form });
}
// size in bytes of a finished file, or null when it does not exist. Any other answer THROWS (never guess a size).
export async function fileSize(c: Cfg, fileId: string): Promise<number | null> {
  const r = await fetch(fileUrl(c, fileId), { headers: base(c) });
  if (r.status === 404) { await r.body?.cancel(); return null; }
  if (!r.ok) { await r.body?.cancel(); throw new Error(`get_${r.status}`); }
  const o = await r.json();
  const n = Number(o?.sizeOriginal);
  if (!Number.isFinite(n)) throw new Error("bad_size_field");
  return n;
}
// true when the file is gone (deleted now or already missing). Any other answer THROWS so the caller keeps counting the space.
export async function deleteFile(c: Cfg, fileId: string): Promise<true> {
  const r = await fetch(fileUrl(c, fileId), { method: "DELETE", headers: base(c) });
  await r.body?.cancel();
  if (r.ok || r.status === 404) return true;
  throw new Error(`delete_${r.status}`);
}
export function downloadFile(c: Cfg, fileId: string): Promise<Response> {
  return fetch(fileUrl(c, fileId, "/download"), { headers: base(c) });
}

// Removes ONE PDF completely: every Appwrite part first, the database row last. The caller has already set status = 'deleting' (doc_mark_deleting).
// If Appwrite refuses, deleteFile throws and the row stays 'deleting' (still counted); the next doc-start / doc-delete of the same teacher retries.
// deno-lint-ignore no-explicit-any
export async function purgeDoc(db: any, c: Cfg, docId: string): Promise<boolean> {
  const { data: parts } = await db.from("doc_parts").select("file_id").eq("doc_id", docId);
  for (const p of parts ?? []) await deleteFile(c, p.file_id as string);
  const { data } = await db.rpc("doc_remove_row", { p_doc: docId });
  return data === true;
}
export const REASON_STATUS: Record<string, number> = {
  teachers_only: 403, bad_title: 400, bad_kind: 400, bad_grade: 400, bad_size: 400, too_large: 413, storage_full: 507,
};
