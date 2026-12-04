# HANDOFF - release 190: ANDROID 1.8.70 + IPHONE 1.9.58 = item 4 (blur + lock on the video cards, from LessonThumb.lockedNow; staff never locked). Items 4, 5, 6 of README_VIDEO_CARDS are now all written on Android + iPhone. NOT compiled. NEXT = owner test and build errors; after that delete README_VIDEO_CARDS.md.

# HANDOFF - release 189: ANDROID 1.8.69 + IPHONE 1.9.57 = item 5 (video as a 16:9 picture card in a 2 / 3 column grid) for student Videos / Courses / Home latest / History, teacher Videos / chapter lessons / paid videos, admin Content; favourites keep strips (video = small picture). Windows 0.9.86 unchanged. NOT compiled. Lock badge still comes from the OLD values (iPhone treats paid server lessons as locked). NEXT = item 4: switch the cards to LessonThumb.lockedNow + blur (applyLock / .lessonLocked), staff never locked; then delete README_VIDEO_CARDS.md.

# HANDOFF - release 188: ANDROID 1.8.68 + IPHONE 1.9.56 = item 6 (cover picture of an uploaded video): auto frame at about 2 s when the file is picked, "Choose / Change cover picture" in the add and edit sheets, YouTube link edit refreshes its picture; stored in thumb / yt_thumb (no SQL, no deploy). WINDOWS 0.9.86 = strings regenerated only. NOT compiled. The cover is not shown in any list yet. NEXT = item 5 (video as a 16:9 picture card; it must use LessonThumb.lockedNow, not the current lessonRow / Access.canView values), then item 4 (blur + lock); then delete README_VIDEO_CARDS.md.

# HANDOFF - release 187: ANDROID 1.8.67 + IPHONE 1.9.55 = Windows items 1-3 of 184-186 (round "+" on teacher Videos + "Add video" sheet title, choose-video-file as a real button, lock + price on an unopened paid course header). Item 4 (blur / lock badge on video pictures) is only prepared in LessonThumb (not shown). WINDOWS 0.9.85 = strings regenerated + a missing-comma build breaker fixed in Core/StringsExtra.cs. NOT compiled. NEXT = video as a picture card (with the picture), which will switch the prepared code on.

# HANDOFF - release 186: WINDOWS 0.9.84 ONLY = lock + price on paid courses not opened for the student; teacher Videos "+" button at the top; choose-video-file and choose-cover are real buttons. NOT compiled. NEXT = owner test, then Android, then iPhone.

# HANDOFF - release 185: WINDOWS 0.9.83 ONLY = videos are now PICTURE CARDS in a grid (not strips) for student / teacher / admin (fix of 184, which only added a small thumbnail to the strip). NOT compiled. OWNER TEST: Videos + Courses as student, Content as teacher (buttons under the picture), admin Content, History, Home latest; narrow + wide window. NEXT = Android, then iPhone.

# HANDOFF - release 184: WINDOWS 0.9.82 ONLY = picture on every video row (YouTube picture / teacher-chosen cover / frame of the file), blurred + lock when paid and not opened, small play badge, size scales with the window. Stored in Lesson.Thumb (yt_thumb) as a small JPEG text: no SQL, no deploy. NOT compiled. OWNER TEST: add an uploaded video (frame appears, change cover by hand), add a YouTube link, paid video as a student (blurred + lock, un-blurs after the teacher opens it), edit a link, Arabic + English, dark + light, narrow + wide window. NEXT = Android, then iPhone.

# HANDOFF - release 183: 12 more gradient themes (36 total) on Windows 0.9.81, Android 1.8.66, iPhone 1.9.54. Windows colour grid now 6 per row to stay on one screen. NOT compiled.

# HANDOFF - release 182: five text styles (sys / serif / narrow / mono / light) in Settings on Windows 0.9.80, Android 1.8.65, iPhone 1.9.53. System fonts only; real Arabic font files are a possible next step. NOT compiled. Open: check the Windows Settings page still fits ONE screen (SETTINGS_READ_FIRST.md) and tell me if the font card does not fit.

# HANDOFF - release 181: WINDOWS 0.9.79 ONLY = sign-in screen sizes tuned (logo 75, fields 48, button 50, spacing) to use the free height. NOT compiled.

# HANDOFF - release 180: 12 more themes on Android 1.8.64 + iPhone 1.9.52 (Windows 0.9.78 regenerated, it had them since 162). NOT compiled. Still open from the owner's list: 5 fonts in Settings (all three apps), then the Windows Settings one-screen rule check.

# HANDOFF - release 179: WINDOWS 0.9.77 = docs only. New SETTINGS_READ_FIRST.md in windows.zip: read it before touching Settings; all settings must stay on one screen (no scrolling). Android / iPhone not affected.

# HANDOFF - release 178: WINDOWS 0.9.76 ONLY = drawn shapes (tick, sign-in icons, logo, eye) no longer mirror in Arabic. NOT compiled. OWNER TEST: tick + icons in Arabic and English; report any other reversed thing by name.\n\n# HANDOFF - release 177: WINDOWS 0.9.75 ONLY = smaller sign-in screen + the create-account tick opens a side column to the left (extra fields) instead of growing down. NOT compiled. OWNER TEST: sign-in fits the window; tick / untick, student + teacher, Arabic + English.

# HANDOFF - release 176: WINDOWS 0.9.74 ONLY = delete student (teacher + admin) removes on the server, CHECKS the server list, and only then deletes the PC copy; a refusal shows the reason (run 021 / 006, or the HTTP code). NOT compiled. OWNER TEST: delete a student as teacher and as admin, wait 40 s, he stays gone.

# HANDOFF - release 175: ANDROID 1.8.63 + IPHONE 1.9.51 = the teacher's delete-student button now removes the student on the server first (rpc teacher_remove_student, SQL 021), like Windows since 166. Needs 021 run once in Supabase. NOT compiled. OWNER TEST: teacher deletes a student, wait 40 s, he stays gone; delete with internet off shows a message and keeps him.

# HANDOFF - release 174: WINDOWS 0.9.73 ONLY = tab transition picker back for student + admin (release 173 had hidden it by mistake). NOT compiled. OWNER TEST: Settings as student / admin / teacher.

# HANDOFF - release 173: WINDOWS 0.9.72 ONLY = student + admin use the teacher's Simple / Classic animation (setting for all roles) and the admin tabs fade like the others. NOT compiled. OWNER TEST: student Home + Courses squares, admin dashboard squares, admin tab clicks, Settings as student / admin.

# HANDOFF - release 172: WINDOWS 0.9.71 ONLY = themed loading bars + settings in 3 / 4 columns on one screen with log out at the bottom. NOT compiled. OWNER TEST: Settings as student, teacher, admin (dark + light, Arabic + English), a progress bar and a waiting bar.

# HANDOFF - release 171: WINDOWS 0.9.70 ONLY = lighter + softer background orbs (cached, 4th orb) and one type scale (Display/H1/Title/H2/Body/Label/Caption). NOT compiled. OWNER TEST: background movement is smooth, headings step evenly, Arabic still Segoe UI.

# HANDOFF - release 170: WINDOWS 0.9.69 ONLY = light depth pass (gradient card edge, card spacing, heading sizes). No blur / shadow / animation. NOT compiled. OWNER TEST: any page with cards, dark + light.

# HANDOFF - release 169: WINDOWS 0.9.68 ONLY = Android glass look (cards sheen, gradient main buttons, field radius 16, tile sheen + edge) + Roboto font embedded. NOT compiled. OWNER TEST: Home cards, main buttons (login, Done), text fields, teacher squares, dark + light, Arabic + English (Arabic must still show Segoe UI).

# HANDOFF - release 168: WINDOWS 0.9.67 ONLY = AlignFix (one straight line for text/icon/image rows) + glass add-question sheet (Ui.GlassSheet, BigPillButton). NOT compiled. OWNER TEST: teacher > Exams > Question bank > add question (dark + light, Arabic + English); look at rows with icon + text on every screen.

# HANDOFF - release 165: WINDOWS 0.9.64 ONLY = side bar tab transitions from the preview page (slide / stretch / flash / fade / wipe / centre, + the old dots), picked in Settings > Tab transition, default slide. Views/NavFx.cs. NOT compiled. OWNER TEST: each of the 7 choices on student, teacher and admin, quick clicks, dark + light, Arabic + English.

# HANDOFF - release 164: WINDOWS 0.9.63 ONLY = side bar tab dots animation (Views/NavFx.cs). NOT compiled.

# HANDOFF - release 163: WINDOWS 0.9.62 ONLY = Settings > Tile animation (Simple / Classic) for the teacher squares. NOT compiled.

# HANDOFF - release 162: WINDOWS 0.9.61 ONLY = courses buttons side by side + glass switch on lessons, lighter Home, simple Quick access entrance, accent-coloured top buttons, gear opens like a square, sounds settings (on/off, entry, tap), 12 more themes (Themes/Colors.Extra.xaml + Core/StringsExtra.cs, Windows only). No SQL / Android strings / deploy. Android 1.8.62 / iPhone 1.9.50 unchanged. NOT compiled: send "error CS" lines. OWNER TEST: courses screen, lesson switch, Home speed, Quick access entrance, gear, sounds off / entry / tap, the 24 themes in dark + light, top buttons colour.

# HANDOFF - release 161: WINDOWS 0.9.60 ONLY = students tab as cards with glass switch + round status pills, activation screen switch, tab switch built after paint + 140 ms fade (teacher + student shells), settings page in two columns. No SQL / strings / deploy. Android 1.8.62 / iPhone 1.9.50 unchanged. NOT compiled: send "error CS" lines. OWNER TEST: Students tab (pills, switch, tap card), click Home / Students / Content quickly (no freeze, no wrong page), Settings in Arabic + English, dark + light. NEXT = whatever still looks bad or lags.
