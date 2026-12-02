# Step 4 setup - PDF files on Appwrite (release 98, about 15 minutes, needs the owner)

What this does: the teacher's app sends each PDF to the server (5 MiB pieces), the server stores it in ONE private Appwrite bucket, and a student's app downloads it from the server only if row level security says that student may see it (his class, or every class). The apps never know the Appwrite key.
Appwrite Free plan = 2 GB in total and 50 MB per file. We keep 1.9 GB as the hard limit (`doc_cap_bytes()`), 1 GiB per PDF, and cut a PDF into parts of 45 MiB (the app joins them again).

## 0. Values already chosen (not secret, written as defaults in functions/_shared/appwrite.ts)
- Endpoint `https://fra.cloud.appwrite.io/v1`, Project ID `6b096c9600062f871703`, Bucket ID `6b09728d000a11799c40`.
- To use another project later, set the optional secrets APPWRITE_ENDPOINT / APPWRITE_PROJECT_ID / APPWRITE_BUCKET_ID.

## 1. The bucket (Appwrite console -> Storage -> the bucket -> Settings)
1. Permissions: add NO role at all (no "Any", no "Users"). Only the server key reads and writes.
2. File security: OFF. Maximum file size: 50 MB (not lower than 45 MiB = 47,185,920 bytes, or the big parts are refused). Compression: none. Antivirus / encryption: leave the defaults.
3. Allowed extensions: leave empty (the parts are stored as raw pieces named by id, not as .pdf).

## 2. The key (the ONLY secret)
Appwrite -> API Keys -> Create: scopes `files.read` + `files.write` (`buckets.read` is fine too), nothing else. Then in Supabase -> Edge Functions -> Secrets add `APPWRITE_API_KEY` (or `supabase secrets set APPWRITE_API_KEY=<key>`). Never in a table, an app or git.
Quick check of the key from a terminal (prints the bucket, not the key):
```
curl -s -H "X-Appwrite-Project: 6b096c9600062f871703" -H "X-Appwrite-Key: <key>" https://fra.cloud.appwrite.io/v1/storage/buckets/6b09728d000a11799c40
```

## 3. The database
Supabase -> SQL Editor -> run `011_docs.sql` once (needs `001_accounts.sql` already run). Every line of `test_011.sql` passed on a local Postgres 16 (see below).

## 4. Deploy the five Functions (CLI, not the dashboard: the dashboard editor does not bundle the shared folder `functions/_shared`)
From the folder `server/supabase`:
```
supabase functions deploy doc-start
supabase functions deploy doc-chunk
supabase functions deploy doc-finish
supabase functions deploy doc-file
supabase functions deploy doc-delete
```
All five keep JWT check ON (they are called by signed-in users).

## 5. How the apps call them (Android since release 100 = DocServer.kt; iPhone and Windows not yet)
- `POST /functions/v1/doc-start` {title, kind: "book"|"file", grade, sizeBytes} -> {docId, partBytes, chunkBytes, parts:[{idx, sizeBytes}]} or {error}. Errors: teachers_only, bad_title, bad_kind, bad_size, too_large (+ maxBytes), storage_full, storage_not_configured.
- `POST /functions/v1/doc-chunk` raw bytes, headers `x-doc-id`, `x-part`, `x-offset` (offset inside the part). Every piece is exactly `chunkBytes` (5 MiB) except the last piece of a part; pieces in order. Answer {ok, done}. A failed piece (502 upload_failed) may be sent again.
- `POST /functions/v1/doc-finish` {docId} -> {ok} or {error:"incomplete", part} (send that part again, then finish again). `{docId, cancel:true}` cancels and gives the space back.
- `GET /functions/v1/doc-file?doc=<id>&part=<n>` -> the bytes of that part (404 when the student may not see it, same as missing). The app joins the parts and keeps the file on the phone.
- `POST /functions/v1/doc-delete` {docId} -> {ok}. The owner teacher or the admin. A delete that Appwrite refuses stays counted and is retried by the next doc-start / doc-delete.
- The apps READ `rest/v1/docs` (id, title, kind, grade, size_bytes, parts, status, created_at) and `rest/v1/doc_parts` (idx, size_bytes); `rpc/doc_usage` shows used / cap for the teacher.

## 6. Tested here / NOT tested here
- Tested: `test_011.sql` on a local Postgres 16 with a stub of the auth schema (reserve, 45 MiB parts, quota 1.9 GB, class lock, students cannot write, only the owner finishes or deletes, delete order). The five Functions type-check (strict TypeScript, stub for Deno).
- NOT tested: the Functions never ran on Supabase and never talked to a real Appwrite. The Appwrite chunked upload (multipart POST, `Content-Range`, `X-Appwrite-ID` on the second piece onwards) was written from the Appwrite SDK behaviour. Make a first test with a small PDF and a 100 MB PDF before real lessons, and send the exact error text if one step fails.
- Class hole closed in release 109: run 012_lock_grade.sql once (a student can no longer change his own `profiles.grade`; only an admin through `admin_set_grade`). Run it BEFORE real students use the PDFs.
