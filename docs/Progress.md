# Injo — Progress Log

**Last updated:** 2027-01-02  
**Active branch:** `feat/v1.2-review-backup-lock-qol` *(branched from `main` / `v1.1.0`; merge only when approved)*  
**Current phase:** Phase 7 (v1.2) in progress — **Slice 7.2** done, starting **Slice 7.3**  
**Next up for fresh session:** **Phase 7 / Slice 7.3** — Day Detail navigation arrows (`‹` / `›`) and horizontal swipe between active days.

---

## Slice Status

| Phase | Slice | Title | Status | Commit | Notes |
| --- | --- | --- | --- | --- | --- |
| 0 | 0.1 | Git setup & Android-only Flutter scaffold | `[x]` Done | `41518d3` | `com.injo.app`, Newsreader+Inter bundled, `flutter_local_notifications ^22.3.3`, analyze/test/APK passed |
| 1 | 1.1 | Theme engine, 10 presets & contrast guard | `[x]` Done | `526a196` | 10 Light/Dark presets, 5 moods, `CustomThemeBuilder`, 9 theme unit tests passed |
| 1 | 1.2 | Core widgets, mood gradient utility & shell | `[x]` Done | `5b4cad7` | 20/20 tests, debug APK built, installed & launched on `CPH2613` via `adb` |
| 2 | 2.1 | Local data layer & repositories | `[x]` Done | `d18aff1` | Drift DB/DAO + codegen, `SettingsRepository`, midnight-rollover provider, 26/26 tests |
| 2 | 2.2 | Onboarding flow (3 pages) | `[x]` Done | `c90d751` | 3-page `PageView`, custom painters, mock gradient thread, 28/28 tests |
| 2 | 2.3 | Today screen & Check-in composer (CRUD) | `[x]` Done | `996ee5d` | 29/29 tests, debug APK built (31.6s); `adb` install skipped (`ca829b23` disconnected) |
| 3 | 3.1 | Review screen (`Your day` & `/review/:date`) | `[x]` Done | `523e73b` | Continuous gradient timeline, soft-blended mood bar, 31/31 tests, installed on `CPH2613` |
| 3 | 3.2 | History screen | `[x]` Done | `75d0c95` | Grouped past days, tap header -> `/review/:date`, tap entry -> edit, 32/32 tests |
| 4 | 4.1 | Settings Appearance & Custom theme sheet | `[x]` Done | `083122c` | `System`/`Light`/`Dark`, 10+`Custom` swatches, HSV/hex live preview sheet, 33/33 tests |
| 4 | 4.2 | Reminders, notifications & Markdown export | `[x]` Done | `e3b2e27` | `ReminderPlanner`, `NotificationService`, boot receiver, interval chips, `.md` export, 38/38 tests |
| 5 | 5.1 | Full verification, emulator smoke test & polish | `[x]` Done | `e3b2e27` | `flutter analyze` clean, 38/38 tests, debug APK built & installed on `CPH2613` via `adb` |
| 6 | 6.1 | Drift schema v2 migration & task data layer | `[x]` Done | `669b524` | Schema v2 (`image_path`, `tasks`, `check_in_task_updates`), atomic migration, recompute, 44/44 tests |
| 6 | 6.2 | Native Android media picker & camera channel | `[x]` Done | `2de668e` | `com.injo.app/media_picker`, `FileProvider`, `ExifInterface`, 1600px JPEG 85%, +3 unit tests |
| 6 | 6.3 | Check-in photo, circular punch & image viewer | `[x]` Done | `2ce1f28` | `ImageViewerScreen` (`InteractiveViewer`+Hero), circular punch, orphan cleanup, 49/49 tests |
| 6 | 6.4 | Todos tab & 5-tab navigation shell | `[x]` Done | `ff8772f` | `Today · Todos · Review · History · Settings`, read-only status sections, 51/51 tests |
| 6 | 6.5 | `#task` inline picker & timeline status pills | `[x]` Done | `b607844` | `#task` token + chip, multi-task updates, empty-text+task submit, pills, 52/52 tests |
| 6 | 6.6 | History story-style calendar & `/day/:date` | `[x]` Done | `5acac70` | Swipeable circular calendar, dots/`X / Y` pill, `DayDetailScreen`, 54/54 tests |
| 6 | 6.7 | Markdown v2 metadata & full v1.1 verification | `[x]` Done | `aa46c5a` | v2 export/import metadata, 55/55 tests, debug APK built (23.7s), installed on `CPH2613` |
| 6 | 6.8 | QA polish: image decode fix, declutter, tasks onboarding & About page | `[x]` Done | `7533dd5` | Fixed `decodeFile` bounds bug, removed example clutter, Todos info popup, 4-page onboarding, `/about` w/ bundled GitHub avatar |
| 7 | 7.1 | Haptics & inline quick-create in `#task` picker | `[x]` Done | `81e004c` | `HapticFeedback.selectionClick()` + inline `+ New task`, analyze clean, test passed |
| 7 | 7.2 | Swipe-to-delete with lossless Undo SnackBar | `[x]` Done | *(this commit)* | Tasks + check-ins `Dismissible`, deferred photo delete, 2/2 undo tests passed |
| 7 | 7.3 | Day Detail navigation arrows & swipe | `[~]` In progress | — | Active-day `PageView` + `‹`/`›` |
| 7 | 7.4 | Weekly & Monthly Review (`Day · Week · Month`) | `[ ]` Pending | — | Mood strip, blended bar, tasks completed |
| 7 | 7.5 | Full `.zip` backup & restore (photos + tasks) | `[ ]` Pending | — | Native Android `ZipOutputStream`/`ZipInputStream` |
| 7 | 7.6 | Biometric / Device PIN App Lock & verification | `[ ]` Pending | — | Native Android `BiometricPrompt` + `KeyguardManager` |

Status key: `[ ]` Pending · `[~]` In progress · `[x]` Done (tested, committed, pushed) · `[!]` Blocked

---

## Environment Snapshot
- **Flutter:** `3.47.6` (stable) / `Dart 3.13.5` at `/mnt/storage/development/flutter/bin/flutter` (not on default `PATH`)
- **Android SDK:** `/mnt/storage/Android/Sdk` (`android-34`, `android-35`, `android-36`, `android-37.0`; `build-tools`: `28.0.3`, `34.0.0`, `35.0.0`, `36.0.0`; `ndk/28.2.13676358`; `cmake/3.22.1`)
- **Runtime Device (`adb`):** Connected physical device `CPH2613` (`ca829b23`, authorized over USB)
- **Git:** Initialized on `main`, remote `origin` = `https://github.com/1hp-Ronit/Injo.git`
- **Pin note:** `flutter_local_notifications` pinned to `^22.3.3` (`compileSdk 36`; `23.x` requires `compileSdk 37` which fails to match `platforms/android-37.0` with this AGP setup)

---

## Verification Log
- **2026-12-29:** Completed `SPEC.md` v2.0 (WCAG AA contrast verified for all 10 Light/Dark presets + 5 mood colors). Created `AGENTS.md`, `docs/implementationPlan.md`, and `docs/Progress.md`.
- **2026-12-29 (Slice 0.1):** Initialized git (`main`), added remote `origin`, scaffolded Android-only Flutter project (`com.injo.app`), bundled `Newsreader` + `Inter` variable `.ttf` fonts, enabled core library desugaring + `POST_NOTIFICATIONS`, pinned `flutter_local_notifications: ^22.3.3`. Verified `flutter analyze` (No issues), `flutter test` (+1 passed), and `flutter build apk --debug` (`app-debug.apk` built cleanly).
- **2026-12-29 (Slice 1.1):** Implemented `Mood`, `InjoPalette`, `AppTypography`, `ThemePresets` (10 curated Light/Dark palettes), and `CustomThemeBuilder` (WCAG contrast guard picking whichever of black/white yields higher contrast). Verified `flutter analyze` (No issues) and `flutter test` (+10 passed).
- **2026-12-29 (Slice 1.2):** Implemented `MoodGradient`, `InjoTimeFormat`, `InjoSwitch`, `PillButton`, `MoodIcon`, `InjoNavIcon`, `TimelineEntryTile`, and 4-tab `StatefulShellRoute.indexedStack` shell (`app_router.dart`, `app.dart`, `main.dart`). Verified `flutter analyze` (No issues), `flutter test` (+20 passed), built debug APK, installed & launched on `CPH2613` (`ca829b23`).
- **2026-12-29 (Slice 2.1):** Implemented Drift `CheckIns` table & `CheckInDao`, generated `.g.dart` outputs, `CheckInRepository`, `AppSettings`, `SettingsRepository`, and `TodayDateKeyNotifier` midnight rollover. Verified `flutter analyze` (No issues) and `flutter test` (+26 passed).
- **2026-12-29 (Slice 2.2):** Implemented 3-page `OnboardingScreen` with `PauseIllustration`, `DayArcBellIllustration`, static mood-gradient mock thread, `SharedPreferences` + live `AppSettings` theme wiring, midnight resume refresh, and `onboardingComplete` routing gate. Fixed compact-viewport overflow via scroll-safe `LayoutBuilder`. Verified `flutter analyze` (No issues) and `flutter test` (+28 passed).
- **2026-12-29 (Slice 2.3):** Implemented `TodayScreen` (empty + reverse-chronological mood-gradient thread, hollow first-of-day ring, no trial badge) and `CheckInScreen` (Create with context-aware prompts + optional mood selector + keyboard-aware `Done`; Edit with tappable time chip, `Save`, and delete confirmation). Fixed Drift close timer cleanup in widget tests. Verified `flutter analyze` (No issues), `flutter test` (+29 passed), and `flutter build apk --debug` (31.6s). `adb` install skipped because `ca829b23` was disconnected.
- **2026-12-29 (Branding):** Replaced Android legacy & adaptive launcher icons with cropped `Design/Logo.png` (tight `320×320` legacy crop; `560×560` optically centered adaptive foreground verified unclipped inside circular mask).
- **2026-12-29 (Slice 3.1):** Implemented `ReviewScreen`, `HourlyTimelineStrip` (continuous active-hour axis with quarter-hour/hourly ticks & chronological mood gradient), and `MoodDistributionBar` (soft-blended proportional gradient over mood-tagged entries only). Verified `flutter analyze` (No issues) and `flutter test` (+31 passed). Built debug APK and installed on `CPH2613`.
- **2026-12-29 (Slice 3.2):** Implemented `HistoryScreen` (empty state + lazy reverse-chronological date groups, tappable headers pushing `/review/:date`, inline mood-gradient threads with tap-to-edit). Verified `flutter analyze` (No issues) and `flutter test` (+32 passed).
- **2026-12-29 (Slice 4.1):** Implemented `SettingsScreen` Appearance section, `ModeSegmentedControl`, `ThemeSwatchPicker` (10 presets + `Custom`), and `CustomThemeSheet` (`useRootNavigator: true`, Dark/Light tabs, HSV picker, hex input, live gradient preview, contrast hint, Reset). Verified `flutter analyze` (No issues) and `settings_appearance_test.dart` (33/33 total).
- **2026-12-29 (Slice 4.2 & 5.1):** Added `RECEIVE_BOOT_COMPLETED` + notification receivers in `AndroidManifest.xml`, `ReminderPlanner`, `NotificationService` (`inexactAllowWhileIdle`, deep-link payloads, `openAppNotificationSettings()`), `MarkdownExportService` (`share_plus`), `Your day` time pickers, expanding `60/90/120/180 min` interval chips, and rescheduling hooks on onboarding and check-in save/delete. Verified `flutter analyze` (No issues), `flutter test` (+38 passed), built `app-debug.apk` (54.0s), and installed/launched on `CPH2613` (`ca829b23`, `--no-streaming`).
- **2026-12-29 (Settings About):** Fetched GitHub info (`1hp-Ronit` — Ronit Kumar, Pune, bio) and added offline-first `About` section at the bottom of `SettingsScreen` with copy-to-clipboard GitHub/repo links (no extra packages or runtime network calls). Fixed lazy `ListView` switch finder in `services_test.dart` (`last`). Verified `flutter analyze` (No issues), `services_test.dart` (5/5), rebuilt `app-debug.apk` (21.3s), and installed/launched on `CPH2613`.
- **2026-12-29 (Clickable links):** Added user-approved `url_launcher ^6.3.3` + Android `https` `<queries>` intent so **GitHub** and **Source code** open directly in the external browser (with clipboard fallback). Verified `flutter analyze` (No issues), `services_test.dart` (5/5), and `app-debug.apk` built (46.4s).
- **2026-12-29 (Import & copy cleanup):** Removed all “interstitial” wording from `onboarding_screen.dart`, `pubspec.yaml`, `README.md`, and `SPEC.md`. Added zero-dependency `MarkdownImportService` (`MethodChannel` + Android `ACTION_OPEN_DOCUMENT` in `MainActivity.kt`) with 12h/24h parsing, multi-line notes, and duplicate skipping; wired `Import journal` under `Settings → Your data`. Verified `flutter analyze` (No issues), `flutter test` (+39 passed), and `app-debug.apk` built (20.1s).
- **2026-12-29 (Mascot & Release v1.0.0):** Added transparent dark/light cat mascot PNGs from `Design/Logo.png` to `TodayScreen` (`88×88` empty state, `34×34` populated header). Verified `flutter analyze` (No issues), `flutter test` (+39 passed), built `app-release.apk` (64.3MB), tagged `v1.0.0`, and published GitHub Release `v1.0.0`.
- **2027-01-02 (v1.1 Planning):** Created branch `feat/v1.1-photos-calendar-todos` from `main`. Finalized decisions for check-in photos (native Android gallery+camera `MethodChannel`, zero new libs), History story-style circular calendar (`/day/:date` Day Detail + mood rings + photo/number/empty states), and persistent `Todos` tab (`Today · Todos · Review · History · Settings`, status updates exclusively via `#task` in check-ins). Updated `SPEC.md` (v3.0), `AGENTS.md`, `docs/implementationPlan.md` (Phase 6, Slices 6.1–6.7), and `docs/Progress.md`.
- **2027-01-02 (Slice 6.1):** Bumped Drift schema `1 → 2` (`image_path` on `check_ins`, `tasks`, `check_in_task_updates` with `ON DELETE CASCADE` & `PRAGMA foreign_keys = ON`, atomic non-destructive `onUpgrade`). Added `TaskStatus`/`TaskItem`/`CheckInTaskUpdateItem`, `TaskDao`, `TaskRepository`, calendar month summaries & earliest-date queries, and canonical task-status recomputation on create/edit/delete. Verified `flutter analyze` (No issues) and `flutter test` (**44/44 passed**, including raw v1→v2 SQLite migration test).
- **2027-01-02 (Slice 6.2):** Added native Android `com.injo.app/media_picker` (`ACTION_OPEN_DOCUMENT` gallery + `ACTION_IMAGE_CAPTURE` with `FileProvider` and zero `CAMERA` permission), background-thread `inJustDecodeBounds` downsample (`<= 1600 px`), `ExifInterface` rotation, JPEG `85%` storage in `filesDir/checkin_images/<uuid>.jpg`, and `ImageAttachmentService` (+ safe orphan deletion). Verified `flutter analyze` (No issues) and `image_attachment_service_test.dart` (3/3 passed).
- **2027-01-02 (Slice 6.3):** Added `ImageViewerScreen` (`InteractiveViewer` `1×–4×`, Hero transition, matte dark scrim, `/image-viewer` route), right-side `48×48 dp` circular photo punch on `TimelineEntryTile` (independent tap handler + optional footer slot), and photo attachment/preview/remove/orphan-cleanup UI in `CheckInScreen` & `TodayScreen`. Verified `flutter analyze` (No issues) and `flutter test` (**49/49 passed**).
- **2027-01-02 (Slice 6.4):** Added `InjoNavIconType.todos`, expanded shell to 5 tabs (`Today · Todos · Review · History · Settings`, compact `11.5 sp` labels), and built `TodosScreen` (`In progress`, `To do`, `Completed today`, collapsible `Earlier completed`, zero direct checkboxes) + `TaskEditorSheet` (add/rename/delete + `#task` hint). Verified `flutter analyze` (No issues) and `flutter test` (**51/51 passed**).
- **2027-01-02 (Slice 6.5):** Added `TaskStatusPills`, `TaskPickerPanel`, `#task` token detection + manual `#task` chip in `CheckInScreen` (multi-task `In progress`/`Done` toggles, removable staged pills, submit enabled with text or `>= 1` staged task update), and timeline status pills on `TodayScreen`. Verified `flutter analyze` (No issues) and `flutter test` (**52/52 passed**, including edit/delete status reversion).
- **2027-01-02 (Slice 6.6):** Replaced scrolling History list with swipeable story-archive-style circular calendar (`CalendarMonthPage`, `MMMM yyyy`, `Sun`–`Sat`, photo+mood ring / elevated number+mood ring / faint empty day / today highlight, bottom dots or `X / Y` pill for `>12` months) and `/day/:date` `DayDetailScreen` (thread, photo punches, task pills, `Review` shortcut). Added `excludeSemantics: true` on day cells for crisp accessibility. Verified `flutter analyze` (No issues) and `flutter test` (**54/54 passed**).
- **2027-01-02 (Slice 6.7):** Updated `MarkdownExportService` to emit optional indented `- *Task:* ...` and ``- *Image:* `...` `` lines (and handle task-only empty notes cleanly), and updated `MarkdownImportService` to ignore those metadata lines without polluting imported notes (keeping v1 `.md` compatibility). Verified `flutter analyze` (No issues), `flutter test` (**55/55 passed**), and `flutter build apk --debug` (23.7s). Ready for hands-on QA on `CPH2613` (`ca829b23`); **do not merge to `main` until approved**.
- **2027-01-02 (Slice 6.8 / QA fixes):** Fixed `"Could not open image stream"` in `MainActivity.kt` (gallery stream opened synchronously while URI grant is valid and copied once to temp cache; checked `bounds.outWidth`/`outHeight` instead of `decodeStream`'s null bounds return). Removed verbose example text from `CheckInScreen`, `TodosScreen`, and `TaskEditorSheet`; added top-right `How tasks work` info popup on `TodosScreen`. Added 4th onboarding page (`Tasks move with your day.`) with `TasksOnboardingPreview`. Replaced inline Settings About section with compact `About` row opening dedicated `/about` `AboutScreen` featuring bundled `assets/images/dev_avatar.jpg` (offline-first). Verified `flutter analyze` (No issues), `flutter test` (**55/55 passed**), and `flutter build apk --debug` (30.9s).
- **2027-01-02 (Slice 7.1):** Added `HapticFeedback.selectionClick()` on `InjoSwitch`, mood selection, and `#task` chip/status pill toggles; added inline `+ New task` quick-create row inside `TaskPickerPanel`. Verified `flutter analyze` (No issues) and `checkin_task_picker_test.dart` (2/2 passed).
- **2027-01-02 (Slice 7.2):** Added `SwipeDeleteBackground`, `TaskRepository.deleteWithSnapshot` / `restoreSnapshot`, `CheckInRepository.restoreEntry`, and end-to-start `Dismissible` swipe-to-delete with lossless Undo SnackBar on `TodosScreen` and `TodayScreen` (deferring photo `.jpg` deletion until SnackBar expires without Undo). Verified `flutter analyze` (No issues) and `swipe_undo_test.dart` (2/2 passed).

---

## Session Handoff Notes
- Active branch: `feat/v1.1-photos-calendar-todos`. Do **not** merge to `main` until user approves.
- Ready to implement **Phase 6 / Slice 6.1** (Drift schema v2 migration, `task_dao.dart`, `task_repository.dart`, calendar summary query, and unit tests).
- Remember: ask before adding any package not already listed in `SPEC.md §6.2`.
