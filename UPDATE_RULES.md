# UPDATE_RULES - اقرأ ده قبل أي تحديث (no version conflicts)

> **بالمصري:** أي حد (أو أي Claude) هيعمل تحديث للمشروع لازم يقرأ الملف ده الأول ويمشي عليه حرفيًا.
> الهدف: ما يبقاش فيه "نسخ متعارضة": ولا اسم zip مكرر، ولا رقم نسخة غلط، ولا SQL يتشغّل مرتين بطريقة غلط، ولا تطبيق من التلاتة يتعدّل ويتنسى التاني.
> لو أي نقطة تحت ماتعرفش تعملها، **وقّف واسأل صاحب المشروع**، ماتخمّنش.

Current package: see `VERSION` (release 140 when this file was added).

---

## 0. The 60-second checklist (do it in this order)

1. Read `VERSION`, the first 3 entries of `CHANGELOG.txt`, and the top of `HANDOFF.md`. Work on top of the LATEST package only.
2. Unzip the three inner zips into a scratch folder. **Edit the existing files. Never rebuild from scratch.**
3. Make the change (rules 2-6 below tell you what else must change with it).
4. Bump the versions (rule 1).
5. Re-zip each inner zip that changed, **under its fixed name** (rule 3).
6. Write the CHANGELOG + HANDOFF entry (rule 7).
7. Name the outer package `NexoraEdu-All-v<release>.zip` and run the final check (rule 8).

---

## 1. Version numbers: every package gets a NEW release

Never ship a changed package under an old release number. Bump all of these together:

| What | Where | How |
|------|-------|-----|
| Package release | `VERSION` -> `release=` | +1 (139 -> 140). Always, even for a docs-only change. |
| Windows version | `VERSION` -> `windows=` **and** `windows.zip/NexoraEdu.csproj` -> `<Version>` | Same number in both. Patch +1 for fixes / docs, minor +1 for a finished part. |
| Android version | `VERSION` -> `android=` **and** `android.zip/app/build.gradle` -> `versionName` **and** `versionCode` | `versionCode` is an integer, +1 every time Android changes. `versionName` must match `VERSION`. |
| iPhone version | `VERSION` -> `ios=` **and** `ios.zip/tools/gen_xcodeproj.py` -> `VERSION` and `BUILD` | Then run `python3 tools/gen_xcodeproj.py` so `project.pbxproj` (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`) matches. |

- Only bump an app's version if **that app's files changed**. If you did not touch iPhone, leave `ios=` and its zip exactly as they are (do not re-zip it).
- `VERSION` and the numbers inside the zips must never disagree. This is the #1 cause of "which one is the new one?" confusion.

## 2. All three apps move together (parity rule)

Android is the reference. Windows reads `android.zip` in CI. iPhone mirrors both.

- A feature or fix that touches behaviour must be done on **Android + iPhone + Windows**, or the CHANGELOG/HANDOFF must say clearly which app is missing it and why ("Android only, iPhone/Windows = next release").
- Keep the same data keys on all apps (`students`, `notes:<email>`, `hist:<email>`, `fav:<email>`, `t_email`, `t_pw`, `a_email`, `a_pw`, `s_role`, `s_email`, `ann`, `p`, ...). Never rename a key; a rename breaks existing users' saved data.
- Do not touch anything marked **Done** in a README parts table unless the task says so.

## 3. File and zip names are FIXED

- Inner zips are always exactly `android.zip`, `ios.zip`, `windows.zip` (the GitHub workflow unzips these exact names). **Do not unzip them in the repo and do not rename them.**
- Never leave two copies side by side: no `windows (1).zip`, `windows-new.zip`, `android_old.zip`. Replace the file under the same name.
- The repo root holds only: `.github/ android.zip ios.zip windows.zip README.md VERSION` (+ the docs and `server/` and `tools/` folders that are already there). Upload the new files over the old ones **in the same commit**, so the repo never holds two versions of one part.
- The outer package is named `NexoraEdu-All-v<release>.zip`. Never reuse an old name, never keep browser-style `(5)` copies.
- Do not leave junk in the package: no `__pycache__/`, `.pyc`, `build/`, `.gradle/`, `bin/`, `obj/`, `.DS_Store`. (`tools/__pycache__/` is already in v139; delete it when you next repack.)

## 4. Strings, colours, and the Windows CI check

The Windows build fails ("Strings and colors must match the Android app") if you change Android strings or colours and forget the generated Windows files.

After **any** change under `android.zip/app/src/main/res/values*/` (strings or colors):

```
cd windows
python3 tools/gen_resources.py ../android/app/src/main/res        # regenerate
python3 tools/gen_resources.py ../android/app/src/main/res --check  # must pass
```

- Commit the 4 generated files (`Resources/strings.ar.json`, `strings.en.json`, `Themes/Colors.Dark.xaml`, `Themes/Colors.Light.xaml`). Do not hand-edit them.
- New strings go in a **new** `strings_v<release>.xml` file (existing pattern) with **both** Arabic and English, and the same keys must exist for iPhone.
- Do not let the generator wipe the `cardGlass` brush in `Colors.*.xaml` (see windows README release 28 note). Keep `WithCulture="false"` on embedded `strings.*.json` in the csproj.

## 5. iPhone: adding / removing / renaming a file

The CI step "Check the Xcode project lists every file" fails if `project.pbxproj` is out of date.
After you add, delete or rename ANY file under `ios/NexoraEdu/`:

```
cd ios
python3 tools/gen_xcodeproj.py          # rewrite
python3 tools/gen_xcodeproj.py --check  # must pass
```

Never edit `project.pbxproj` by hand.

## 6. Server / SQL / Edge Functions (the place where "conflicts" hurt most)

The owner runs SQL by hand in the Supabase SQL Editor, in order. So:

- **Never edit an old migration** (`001` ... `016`) that the owner may already have run. Add a **new** file with the next number: `017_<name>.sql`, `018_...` (no gaps, no duplicates, never reuse a number).
- Every migration must be **safe to run twice** (`create ... if not exists`, `add column if not exists`, `create or replace function`, `drop policy if exists` before `create policy`).
- Put at the top of the file: what it does, "run after NNN", and any one-time line the owner must run by hand (like `update public.profiles set activated = true where role = 'student';` in 016). Say it again in HANDOFF.
- A new RPC/table needs: grants (`authenticated`, never `anon` unless intended), RLS policies, and a `test_<NNN>.sql` when it is security-related (pattern: `test_015.sql`).
- **App and server must stay compatible with each other.** If the app calls a new server function, the HANDOFF entry must say: "run migration NNN BEFORE installing this build" (or the app must fail gracefully when the function is missing). Old app builds still in students' hands must not break: add, don't remove or rename columns/functions.
- Edge Functions: changing `supabase/functions/<name>/index.ts` means the owner must **re-deploy that function**. Say which ones in HANDOFF. Shared code lives in `functions/_shared/`; if you change it, list every function that imports it.
- Never put secrets (service keys, Paymob / B2 / Appwrite / Telegram tokens) in any file. The `sb_publishable_...` key already in `keepalive.yml` is the public one; leave it.

## 7. Documentation: what to write every time

1. **`CHANGELOG.txt`**: add a new entry **at the top**: `Release N (Android x, iPhone y, Windows z) - YYYY-MM-DD` + what changed + which files + what is still missing. Do not edit old entries (exception: fixing a plain mistake, and say so).
2. **`HANDOFF.md`**: add one line **at the top**: `# HANDOFF - release N: ...` with the state, what is NOT compiled/tested, what the owner must run (SQL / deploy), and the NEXT step.
3. **`README.md`** (root): update only the sentence that lists the latest release; keep it short.
4. The Windows README parts table (`windows.zip/README.md`) only if a part's status changed.
5. Always say honestly if it was **not compiled / not tested here**. Never write "done" for something nobody built.

## 8. Final check before you hand over the package

Run these and make sure each passes:

```bash
# 1) versions agree
cat VERSION
unzip -p windows.zip NexoraEdu.csproj | grep '<Version>'
unzip -p android.zip app/build.gradle | grep -E 'versionCode|versionName'
unzip -p ios.zip tools/gen_xcodeproj.py | grep -E "^(VERSION|BUILD)"

# 2) only the three fixed inner zips, no duplicates
ls *.zip        # expect exactly: android.zip ios.zip windows.zip

# 3) migrations are numbered in a row, no duplicate numbers
ls server/supabase/*.sql | grep -v test_ | sort

# 4) strings / colours still match (if Android res changed)
(cd windows && python3 tools/gen_resources.py ../android/app/src/main/res --check)

# 5) iPhone project lists every file (if any ios file was added/removed)
(cd ios && python3 tools/gen_xcodeproj.py --check)
```

Then confirm: the outer zip is `NexoraEdu-All-v<release>.zip`, `release=` in `VERSION` equals that number, and the CHANGELOG top entry has the same number.

## 9. If you are not sure

- Two sources disagree (e.g. HANDOFF vs CHANGELOG)? Trust the **code**, fix the wrong document, and say so in the CHANGELOG.
- The owner's request would break a rule above (e.g. "edit migration 012")? Do not do it silently: explain, and offer the safe way (new migration).
- Never "clean up" or reformat files you were not asked to change. Small, focused diffs only.
- Nobody runs builds here: the build happens in GitHub Actions. If a build fails, the owner sends the `e:` / `error CS` / `error:` lines and you fix exactly those.

## 10. Icons are LINE icons (owner rule, release 204)

- Every icon the project shows, in any app, is a hand-drawn line (stroke) icon. No emoji, no symbol from a font (Segoe MDL2, Material font, SF symbol text), no ready-made glyph next to a label.
- Windows: use `LineIcon` (`Views/LineIcon.cs`). A new icon = a new path in `LineIcon.Paths` (24 x 24 grid, stroke only). Do not add a TextBlock with an icon font.
- Android / iPhone: draw the icon as a vector with stroke only (same shapes as Windows when there is one).
- When the owner asks for ONE change, add only line icons for that change; do not rework other icons unless asked.
