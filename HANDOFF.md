# HANDOFF - release 217: WINDOWS 0.9.113 ONLY = teacher screens from the owner photos: round "+" fixed (FabButton), Courses add buttons = two pills in the title line, Announcements add = round "+", Students filter = one bar with a sliding thumb (Ui.Segmented). NOT compiled and NOT tested. OWNER TEST: see CHANGELOG release 217.
# HANDOFF - release 216: WINDOWS 0.9.112 ONLY = 8 more side bar shapes (13 in all, open + closed state each; "separate buttons" gather into one bar when closed). Default = floating = the original look. NOT compiled and NOT tested. OWNER TEST: see CHANGELOG release 216. NEXT = fix any error CS, drop the shapes the owner does not like, then the teacher photo.
# HANDOFF - release 215: WINDOWS 0.9.111 ONLY = Settings > Transitions 4th tab "Side bar": expand / shrink movement (5 choices) + side bar shape (float, tight, square, capsule, docked), previews + "Try it on the bar". NOT compiled and NOT tested. OWNER TEST: see CHANGELOG release 215. NEXT = fix any error CS, then the teacher photo on the video server (still open from round 2).
# HANDOFF - release 214: WINDOWS 0.9.110 ONLY = ROUND 2 (transitions part): new long "Transitions" bar in Settings above Log out -> Transitions page (Pages / Pop-ups / Opening tiles, each choice a card with a small looping preview + "Try it now"); choices are really applied to page changes, pop-ups and the opening glass (TransitionFx). Defaults = the old movements. NOT compiled and NOT tested. NOT done from round 2: the teacher's photo on the video server (needs a server look first). OWNER TEST: see CHANGELOG release 214 (also check Settings still fits at 1000 x 650). NEXT = fix any error CS, then the teacher photo.
# HANDOFF - release 213: WINDOWS 0.9.109 ONLY = ROUND 1 of 2: class page cards with depth + website background (DepthCard, AmbientFx), pages scroll under the top pill, no scroll bars + smooth wheel / arrows (SmoothScroll), small side bar no longer cuts the class disc / photo. NOT compiled and NOT tested. ROUND 2 (next) = more tab-transition choices in Settings + the teacher's photo saved on the video server (B2 via Supabase functions) and shown in the small side bar and to students; this needs a server look first (SQL / deploy will be named then). OWNER TEST: see CHANGELOG release 213.
# HANDOFF - release 212: WINDOWS 0.9.108 ONLY = the "after" look: tonal theme colours (Core/Tonal.cs, shades of one hue: screen < side bar / cards < hover, deep banner), the teacher's first screen is a FULL class page (banner + 3 big class cards, no dark scrim), the teacher side bar is back with a class block and an "All classes" button, the top strip is a small app surface that shows a title (MainWindow.SetTopTitle). NOT compiled and NOT tested. OWNER TEST: see CHANGELOG release 212. NEXT = whatever the owner sees on screen (bright themes on the banner, cards filling the height, teacher side bar photo updates after a re-open).

# HANDOFF - release 211: WINDOWS 0.9.107 ONLY = ROUND 2 of 2: new add-video / lesson / edit-lesson sheets (big pick box, square cover box, dividers, free | paid side by side with the price field growing downwards), one round "+" on PDF that asks book or file, blur behind every pop-up (Ui.BlurOn / BlurOff), dead SettingsPage.ProfileStrip / Who removed. NOT compiled and NOT tested. OWNER TEST: see CHANGELOG release 211. If the blur is slow, lower BlurRadius / BlurAnimated in Ui.cs. NEXT = whatever the owner sees on screen (Settings one-screen height and admin side photo are still unchecked).
# HANDOFF - release 210: WINDOWS 0.9.106 ONLY = ROUND 1 of 2: no title strip (own corner pill, X at the corner), side bar full height with equal top / bottom gap and round rings round the icons when small, My account as a social-media profile (AccountHeader: photo, name pencil, locked email; moved out of Settings). NOT compiled or tested. ROUND 2 = PROMPT_round2.md (add video / cover / free-paid sheet, PDF "+" choice, blur on pop-ups). OWNER TEST: see CHANGELOG release 210.

# HANDOFF - release 209: WINDOWS 0.9.105 ONLY = teacher has no side bar (slim top tab row instead), side bar small mode keeps everything in place, Settings re-laid out with one slim Themes row, new full-window Themes screen (themes + pop-up colours with a sample), new home / cog icons, calmer colours, one page transition (Views/ThemesPage.cs, PageFx.cs). NOT compiled or tested. OWNER TEST: see CHANGELOG release 209. NEXT = student activation, as the owner said.

# HANDOFF - release 206: WINDOWS 0.9.102 ONLY = the quick-search pill shows on Home only, in the top end corner of the banner; the empty 50 px strip on top of every student page is removed (Views/Student/HomePage.xaml, StudentShell.xaml, SearchIsland.cs). NOT compiled or tested. OWNER TEST: see CHANGELOG release 206.

# HANDOFF - release 205: WINDOWS 0.9.101 ONLY = five look changes from the preview: Courses = chapters column + lessons grid, small quick-search pill (Dynamic Island style, Ctrl+K, Views/Student/SearchIsland.cs), continue card in the Home banner, section-heading / corner scale, two soft shadows. NOT compiled or tested. OWNER TEST: see CHANGELOG release 205.

# HANDOFF - release 204: WINDOWS 0.9.100 ONLY = every icon of the Windows app is a hand-drawn line icon (new Views/LineIcon.cs; Glyph = old MDL2 key or name; stroke = inherited Foreground). No Segoe MDL2 font left. NOT compiled or tested. OWNER TEST: look at every screen (student, teacher, admin, settings, video window, window buttons) in dark + light and Arabic + English; any icon that looks wrong = its path in LineIcon.Paths. OWNER RULE (also UPDATE_RULES rule 10): every new or changed icon in the project is a line icon, no emoji, no font symbol. Android / iPhone still use their own icons (not part of this release).

# HANDOFF - release 203: WINDOWS 0.9.99 ONLY = Courses tab: four squares -> one row of four tabs (Courses / Videos / PDF / Announcements) with hand-drawn line icons (Views/Student/LineIcons.cs), the chosen list shows below (SubjectsKindPage embedded). NOT compiled or tested. OWNER TEST: tab switch, counts, open a chapter / PDF / video from inside a tab, back from a video, Arabic + English, dark + light. NEXT: chapters column + lesson grid + continue button only if the owner asks.

# HANDOFF - release 202: WINDOWS 0.9.98 ONLY = preview items 8-11: empty-state cards with icon (Ui.Empty), scroll thumb accent on hover, chapter rings on student Home, Ctrl+B for the side bar. Android / iPhone stay as they are (owner choice). NOT compiled or tested. OWNER TEST: an empty list on each side (icons look right, no empty square = a wrong glyph), chapters with / without lessons, long chapter names, Ctrl+B with the Arabic keyboard, Ctrl+B in Settings (must do nothing). NEXT = owner picks from items 1-7 (teacher / admin home look, top bar + Ctrl+K, hover shadow, video cards, max width, auto-collapse, section headings).

# HANDOFF - release 201: WINDOWS 0.9.97 ONLY = step 4 rest: student Home counters are icon cards, and the ring / progress bar / numbers animate from 0 on open (not replayed if rebuilt within 6 s). NOT compiled or tested. OWNER TEST: Home with 0 lessons / 0 books, with progress, narrow + wide window, Arabic + English, flat + gradient, Cairo line height inside the cards. NEXT = owner decides: same look on Android / iPhone, or step 7 (top bar with search).

# HANDOFF - release 200: WINDOWS 0.9.96 ONLY = Cairo font (embedded, default text style) in place of Roboto, with LineSpacing 1.55 / Baseline set in Core/UiFonts.cs. NOT compiled or tested. OWNER TEST: Arabic + English text height, buttons, cards, Settings still on ONE screen at 1000 x 650, SemiBold / Bold weights look right (if every bold looks the same, the SemiBold file is not being picked). NEXT = counter cards (rest of step 4), then the same look on Android / iPhone.

# HANDOFF - release 199: WINDOWS 0.9.95 ONLY = floating side bar (gap + rounded all round) that the round button at its top shrinks to tab icons and back; kept in Prefs.SideSmall. Applies to student, teacher and admin. NOT compiled or tested. OWNER TEST: open / close it on each side, Arabic + English, dark + light, flat + gradient, the teacher class gate (dark cover on the bar), tab slide effect, window at 1000 x 650. NEXT = counter cards (rest of step 4), Cairo font (owner sends the .ttf), then the same look on Android / iPhone.

# HANDOFF - release 198: Windows 0.9.94 = flat / gradient switch under the themes. NOT compiled / not run; Settings one-screen rule not checked. NEXT: owner tests; then floating side bar.

# HANDOFF - release 197: Windows 0.9.93 = student home in two columns. NOT compiled / not run. NEXT: owner tests; then floating side bar.

# HANDOFF - release 196: Windows 0.9.92 = flat blue default look, flat themes, calm green theme, big home banner. NOT compiled / not run. No SQL / deploy. NEXT: owner tests; then two columns + floating side bar.

# HANDOFF - release 195: Android 1.8.71 = font fix, separate Themes screen, one-colour themes (no blue bottom). Windows 0.9.91 = regenerated strings only. NOT compiled or tested on a device. No SQL / deploy. NEXT: owner tests; then the same three changes on iPhone.

# HANDOFF - release 194: WINDOWS 0.9.90 ONLY = pop-up colours as gradients + clear glass (Ui.SheetBrushFor). NOT compiled. NEXT = error lines if any, then owner test.

# HANDOFF - release 193: WINDOWS 0.9.89 ONLY = 12 more themes (48), 24 pop-up colours, pop-in / fade-out animation on every pop-up (Ui.GlassFrame). NOT compiled. NEXT = error lines if any, then owner test.

# HANDOFF - release 192: WINDOWS 0.9.88 ONLY = glass pop-ups tinted by the theme, big OK button (Ui.OkButton), Settings > Pop-up colour (Prefs.SheetTint), Settings in 4 equal-height columns (SettingsPage.Fit). Android 1.8.70 / iPhone 1.9.58 unchanged (the same pop-up look is NEXT for them if wanted). NOT compiled. NEXT = send the next error lines if any, then test the Settings page at 1000 x 650.

# HANDOFF - release 191: WINDOWS 0.9.87 ONLY = build fix in Core/Prefs.cs (Put took bool but Font passes a string, CS1503). Android 1.8.70 / iPhone 1.9.58 unchanged. NOT compiled. NEXT = send the next error lines if any, then test items 4, 5, 6.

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
