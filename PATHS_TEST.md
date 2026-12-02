# PATHS_TEST - اختبار المسارات (PROMPT_remaining بند 6) - release 116

اتقرا من الكود (Android 1.8.42). ماحدش شغّل حاجة: مفيش toolchain ولا سيرفر هنا. الجزء اللي تحت "على الجهاز" لازم يتجرّب بعد البناء.

## 1) مدرس بصف فاضي
- الكود: البلاطة بتعرض `students_count` = 0؛ جوه الصف تاب الطلاب بيفتح شاشة فاضية (`empty_students`)، والمتوسط الرسمي بيطلع "-". مفيش crash متوقع (كل الحسابات على قوائم فاضية).
- على الجهاز: افتح صف من غير طلاب ولا محتوى، لف على التابات الخمسة، واضغط "أضف" من الكروت السريعة (المحتوى بيتسجّل على الصف المفتوح).

## 2) طالب بدون صف
- الكود: التسجيل بيحط دايمًا صف (أول واحد افتراضي)، فالحالة دي مش بتحصل من التطبيق. لو الصف فاضي (بيانات قديمة / معدّلة): الطالب بيشوف المحتوى اللي من غير صف بس (`visibleTest`)، ومش بيظهر في أي صف من التلات عند المدرس ولا في عدّاد البلاطات؛ الأدمن بيشوفه تحت "الكل".
- على الجهاز: مش محتاج اختبار لو ماحدش عدّل البيانات بإيده.

## 3) حذف طالب
- الكود: الأدمن بيحذف من السيرفر الأول (`remove_student`، محتاج 006)؛ لو مفيش نت ما بيتحذفش حاجة؛ لو السيرفر رفض (مش أدمن حقيقي) بيتحذف المحلي بس. المحلي بيمسح: الحساب، النتايج، الإجابات + صورها، الصورة الشخصية، المفضلة / الملاحظات / السجل.
- على الجهاز: احذف طالب عنده نتايج وواجب، وتأكد إن عدّاد البلاطة نقص وإن تليفونه بيطلع منه (guard) لما يفتح بنت.

## 4) تغيير صف
- الكود: الأدمن بس، من كارت الطالب > "تغيير الصف". السيرفر الأول (`admin_set_grade`، محتاج 012) وبعدين النسخة المحلية.
- ملاحظة مهمة: تليفون الطالب نفسه بيفضل على صفه القديم محليًا، لأن مفيش حاجة بترجّع `profiles.grade` للتليفون. الـ PDF على السيرفر بيتبع الصف الجديد، والمحتوى المحلي لأ. محتاج خطوة "سحب الصف" في ServerSync.
- على الجهاز: غيّر صف طالب، وشوف البلاطات عند المدرس (العدّاد بينتقل)، وإن الطالب بيشوف PDF صفه الجديد بعد ما يفتح بنت.

## قبل أي اختبار على السيرفر
شغّل بالترتيب: 006، 011، 012 (مرة واحدة)؛ وبعدها test_012.sql على Postgres (محدش جرّبه).


## Windows release 127 - server content / upload / playback / grants (code review only; NOT run)

- Teacher/admin opens the app after signing in: ContentSync flushes the persisted ID outbox, then pulls server chapters, lessons and visible lesson_sources. Only UUID IDs are mirrored; 12-character legacy IDs and their local video files remain local.
- Teacher adds a chapter, adds a YouTube lesson, edits title / price / publish state, reorders, then deletes: verify rows and positions in Supabase and verify the dependent lesson/source rows are removed in the correct order.
- With a UUID chapter selected, upload a video: the lesson row must reach Supabase before upload-url is requested; progress must advance; Cancel must cancel the request and remove the pending lesson / reservation. A failed upload must not leave a playable lesson.
- With an old short-ID chapter selected, upload a video: it must still copy to `%APPDATA%\NEXORA EDU\data\videos` and play locally as before.
- Student opens a UUID lesson: access_lesson must be checked first; locked and offline / server-error cases must never fall back to a cached local grant. Free / granted lessons obtain their source only through play-url.
- Uploaded UUID video: play from the signed URL, let the URL approach expiry, verify it renews without losing position or play/pause state. YouTube UUID video: verify server-returned ytId opens.
- Teacher grants / revokes a UUID chapter or lesson by student email: active grants refresh from teacher_list_grants_email; grant / revoke use the server RPCs. Legacy short-ID grants remain local. The old local grant history panel does not yet include server grant_log rows.
- Required before these tests: run 013_content_sync.sql and 014_grants_sync.sql in Supabase after earlier migrations; student must have an active Supabase account with matching email.
- This release was not built or run; the above are manual acceptance checks, not passed tests.


## Release 128 - server grant history / account linking (code review only; NOT run)

- Owner runs `015_grant_log_email.sql` after `014_grants_sync.sql` (and the earlier required migrations).
- Create / confirm a real Supabase student account whose `auth.users.email` matches the email stored for that student in the teacher app; the profile must have `role = student`. Grant by email requires `active = true`.
- Sign in as the teacher, open a UUID-backed lesson or course for that student, then revoke it. The server `grant_log` must contain both `grant` and `revoke` rows.
- Reopen the student profile on Android, iPhone and Windows: both events must appear with target, mode, actor label and date. Refreshing / signing in on another device must not erase the server history.
- A local short-ID grant must continue to appear in the local history and must not be duplicated by the server query.
- Verify a different student cannot read the history and an anonymous request cannot execute the RPC. `test_015.sql` checks function security / execute grants and provides the account-email lookup; the app acceptance checks above still require real accounts and a signed-in teacher.
- The RPC returns up to 5000 most recent events per student. Pagination beyond that is not implemented.


## Release 129 - course completion certificate (code review only; NOT run)

- On each platform, sign in as a student with a course containing two published lessons in the student's grade. The certificate button must not appear before either lesson is opened.
- Open the first lesson: button remains hidden. Open the second lesson and return to Courses: button appears. Hidden lessons and lessons from another grade must not affect completion. A chapter with zero published lessons never receives a certificate.
- Open the certificate twice: preview shows the same first-issued date and same 10-character deterministic number. The teacher name is optional. Long course titles must wrap / truncate within the certificate frame.
- iPhone: Photos add-only prompt appears only when needed; save should create a PNG in Photos. Denying permission must show a failure message, not claim success.
- Windows: Save opens a PNG SaveFileDialog; the saved file must open as a 1600x1130 PNG.
- Android remains unchanged except the neutral button / success labels; Android 10+ saves to Pictures/NexoraEdu; Android 8-9 uses the app pictures folder.
- Certificate issue date and number are local only. No public verification or server record exists. The 200-item watch-history limit still applies.
