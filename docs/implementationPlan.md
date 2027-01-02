# Injo — Implementation Plan

Source of truth: [`SPEC.md`](../SPEC.md)  
Live tracker: [`docs/Progress.md`](Progress.md)  
Remote: `https://github.com/1hp-Ronit/Injo.git`

## Per-Slice Workflow
For every slice below, follow this loop strictly:
1. **Load context:** Read `AGENTS.md`, this file, and `docs/Progress.md` (plus only the relevant `SPEC.md` section).
2. **Plan:** State the exact files to create/edit before writing code. Stop and ask if any new package beyond `SPEC.md §6.2` is needed.
3. **Implement:** Build only the active slice — keep diffs small and focused.
4. **Verify:** Run `/mnt/storage/development/flutter/bin/flutter analyze` and `/mnt/storage/development/flutter/bin/flutter test`. For UI/runtime slices, run on the connected Android device via `adb` (`CPH2613`, serial `ca829b23`) when visual/notification verification is needed.
5. **Record & ship:** Update `docs/Progress.md` with status, test summary, and commit SHA; commit and push to `origin` (`https://github.com/1hp-Ronit/Injo.git`).
6. **Reset context:** Start the next slice in a fresh session (or `/compact`) so context stays clean.

---

## Phase 0 — Repo & Flutter Scaffold

### Slice 0.1 — Git Setup & Android-Only Flutter Scaffold
- Initialize git repo (`main`), add remote `origin` = `https://github.com/1hp-Ronit/Injo.git`, ensure `.gitignore` covers Flutter/Android build artifacts (and keep `Design/` or confirm whether to commit it).
- Scaffold Flutter Android-only project with app name `Injo` and package ID `com.injo.app` (without overwriting `SPEC.md`, `AGENTS.md`, `docs/`, or `Design/`).
- Add approved dependencies from `SPEC.md §6.2` to `pubspec.yaml` (ask before adding anything unlisted) and bundle `Newsreader` + `Inter` fonts under `assets/fonts/`.
- **Verify:** `flutter analyze`, default smoke `flutter test`, `flutter build apk --debug`.
- **Commit:** `chore: scaffold flutter project and configure repo` → push.

---

## Phase 1 — Design System, Core Widgets & App Shell

### Slice 1.1 — Theme Engine, 10 Presets & Contrast Guard
- Files: `lib/core/theme/injo_palette.dart`, `lib/core/theme/theme_presets.dart`, `lib/core/theme/custom_theme_builder.dart`, `lib/core/theme/app_typography.dart`, `lib/data/models/mood.dart`.
- Implement all 10 Light/Dark presets (`Paper`, `Sage`, `Dusk`, `Ocean`, `Clove`, `Clay`, `Moss`, `Amber`, `Slate`, `Rose`), 5-level `Mood` enum with Light/Dark colors, and contrast-safe token derivation for custom `(background, accent)` pairs.
- **Tests:** Unit tests verifying WCAG AA contrast across all 20 preset palettes, all 10 mood colors, and custom dark/light auto-derivation edge cases.
- **Commit:** `feat(theme): add 10 light/dark presets, mood palette, and custom builder` → push.

### Slice 1.2 — Core Widgets, Mood Gradient Utility & Navigation Shell
- Files: `lib/core/utils/mood_gradient.dart`, `lib/core/utils/time_format.dart`, `lib/core/widgets/injo_switch.dart`, `lib/core/widgets/pill_button.dart`, `lib/core/widgets/mood_icon.dart`, `lib/core/widgets/timeline_entry_tile.dart`, `lib/core/router/app_router.dart`, `lib/app.dart`, `lib/main.dart`.
- Implement shared gradient stop builders (vertical thread, horizontal axis, soft-blended proportional mood bar), OS 12h/24h formatting, custom outlined switch, pill button, 5 custom-painted mood icons, shared timeline row (hollow first-of-day ring + non-bisecting gradient connector), and 4-tab `StatefulShellRoute.indexedStack` shell (`Today`, `Review`, `History`, `Settings`).
- **Tests:** Unit tests for `mood_gradient.dart` (0/1/2/many entries, untagged accent blend, same-timestamp stops) + widget tests for bottom nav tab switching and `InjoSwitch`.
- **Commit:** `feat(core): add gradient utils, reusable widgets, and 4-tab shell` → push.

---

## Phase 2 — Data Layer, Onboarding & Core Check-in Loop

### Slice 2.1 — Local Data Layer & Repositories
- Files: `lib/data/db/app_database.dart`, `lib/data/db/check_in_dao.dart`, `lib/data/models/app_settings.dart`, `lib/data/repositories/check_in_repository.dart`, `lib/data/repositories/settings_repository.dart`.
- Implement Drift `check_ins` table (UUID PK, `content`, nullable `mood`, `created_at`, indexed `local_date`, nullable `updated_at`), reactive `.watch()` queries, `SharedPreferences`-backed `SettingsRepository` (including Dark/Light custom scheme fields + `intervalReminderMinutes` default `90`), and midnight-rollover date provider.
- **Tests:** Unit tests using in-memory Drift DB (insert, edit, delete, `local_date` grouping, reverse-chron ordering, midnight rollover, settings persistence).
- **Commit:** `feat(data): add drift database, check-in dao, and settings repository` → push.

### Slice 2.2 — Onboarding Flow (3 Pages)
- Files: `lib/features/onboarding/onboarding_screen.dart`, `lib/features/onboarding/widgets/pause_illustration.dart`, `lib/features/onboarding/widgets/day_arc_bell_illustration.dart`.
- Implement 3-page `PageView` matching `SPEC.md §4.1` verbatim copy, `CustomPainter` illustrations, static mood-gradient mock thread (hollow `09:05` first-of-day node), `Skip`, `Next`, `Turn on reminders`, and `Not now`. Gate initial route on `onboardingComplete`.
- **Tests:** Widget tests for page navigation, `Skip`, `Not now`, and persistence of `onboardingComplete`.
- **Commit:** `feat(onboarding): implement 3-step onboarding flow and illustrations` → push.

### Slice 2.3 — Today Screen & Check-in Composer (Create / Edit / Delete)
- Files: `lib/features/today/today_screen.dart`, `lib/features/checkin/checkin_screen.dart`.
- Implement Today empty state (`No check-ins yet today. Pause, and note how you start.`), no trial badge, vertically centered / scrollable populated reverse-chronological mood-gradient thread, centered `+ Check in` pill FAB, and full-screen composer supporting Create (context-aware dual serif prompts, underline input, optional mood toggle, keyboard-aware `Done`) and Edit (tappable time chip, `Save`, delete icon + confirmation dialog).
- **Tests:** Widget tests for empty → create first check-in → create second (gradient + hollow bottom ring) → edit text/mood/time → delete confirmation flow.
- **Emulator check:** Boot/connect Android emulator or device to verify keyboard insets, typography, and gradient thread rendering.
- **Commit:** `feat(today): add today thread and create/edit/delete check-in composer` → push.

---

## Phase 3 — Review & History

### Slice 3.1 — Review Screen ("Your day" & `/review/:date`)
- Files: `lib/features/review/review_screen.dart`, `lib/features/review/widgets/hourly_timeline_strip.dart`, `lib/features/review/widgets/mood_distribution_bar.dart`.
- Implement today Review tab and pushed `/review/:date` route (with back chevron), empty state, continuous horizontal mood-gradient axis spanning `[first.hour, max(first.hour + 1, last.hour + 1)]` with quarter-hour/hour ticks, soft-blended proportional mood bar over mood-tagged entries only, percentage breakdown rows, and `{n} check-in(s)` footer.
- **Tests:** Unit tests for mood percentage rounding (including untagged exclusions) + widget tests for single-hour, multi-hour, empty, and past-date route states.
- **Commit:** `feat(review): implement continuous gradient timeline and mood summary` → push.

### Slice 3.2 — History Screen
- Files: `lib/features/history/history_screen.dart`.
- Implement empty state (`No earlier check-ins yet.`), lazy reverse-chronological date groups (`localDate < today`), tappable date headers pushing `/review/:date`, inline `TimelineEntryTile` threads with mood gradients, and tap-entry-to-edit.
- **Tests:** Widget tests for empty state, multi-day grouping, header tap routing to `/review/:date`, and entry tap opening Edit mode.
- **Commit:** `feat(history): add past-day grouped archive with tap-to-review` → push.

---

## Phase 4 — Settings, Custom Theme Picker, Reminders & Export

### Slice 4.1 — Settings Appearance & Custom Color Scheme Picker
- Files: `lib/features/settings/settings_screen.dart`, `lib/features/settings/widgets/mode_segmented_control.dart`, `lib/features/settings/widgets/theme_swatch_picker.dart`, `lib/features/settings/widgets/custom_theme_sheet.dart`.
- Implement `System` / `Light` / `Dark` segmented control, horizontal 11-swatch picker (`10` presets + `Custom`), and Custom Color Scheme sheet with separate Dark & Light `Background` + `Accent` pickers (color wheel + `#RRGGBB` hex input), live preview card, low-contrast hint, and Reset action.
- **Tests:** Widget tests for mode switch, preset selection, live theme update, custom hex input validation, and Dark/Light auto-derivation toggle.
- **Commit:** `feat(settings): add appearance controls and custom color scheme sheet` → push.

### Slice 4.2 — Reminders, Local Notifications & Markdown Export
- Files: `lib/data/services/notification_service.dart`, `lib/data/services/markdown_export_service.dart`, `lib/features/settings/settings_screen.dart` (Reminders + Your data sections).
- Wire `Your day` time pickers (rejecting `end <= start`), `Start of day`, `End of day`, and `Remind me to check in` switches (`InjoSwitch`), expanding inline interval chips (`60 / 90 / 120 / 180 min`, default `90`), Android `POST_NOTIFICATIONS` permission flow, `inexactAllowWhileIdle` scheduling (skip start-of-day if already checked in; reset interval on new check-in within day window; deep-link taps to Composer / Review), and `Export journal` Markdown generation + `share_plus` share sheet.
- **Tests:** Unit tests for reminder scheduling windows, skip-if-checked-in logic, and Markdown export format; widget tests for interval chips and empty-journal export SnackBar.
- **Emulator check:** Verify Android notification permission prompt, reminder scheduling, and share sheet launch.
- **Commit:** `feat(settings): add local reminders, interval chips, and markdown export` → push.

---

## Phase 5 — Final Verification & Polish

### Slice 5.1 — Full Verification, Emulator Smoke Test & Visual Parity
- Run full `flutter analyze`, `flutter test`, and `flutter build apk --debug`.
- Smoke-test on Android emulator/device across all screens comparing against `Design/` (checking dark/light modes, 10 themes + custom scheme, keyboard insets, midnight rollover, notifications, Markdown export, and accessibility font scaling).
- Fix any visual or runtime regressions, update `docs/Progress.md` to Complete, commit, and push.
- **Commit:** `chore: finalize tests, emulator verification, and visual polish` → push.

---

## Phase 6 — v1.1 Features (Branch: `feat/v1.1-photos-calendar-todos`)

> **Branch rule:** All slices below commit and push to `origin/feat/v1.1-photos-calendar-todos`. Do **not** merge to `main` until the user verifies and approves.  
> **Dependencies rule:** Zero new Flutter packages required (uses native Android `MethodChannel` + `FileProvider` + `android.media.ExifInterface`).

### Slice 6.1 — Drift Schema v2 Migration & Task Data Layer
- Files: `lib/data/db/app_database.dart` (bump `schemaVersion` `1 → 2`, `onUpgrade`, `PRAGMA foreign_keys = ON`, `imagePath` column on `CheckIns`, new `Tasks` & `CheckInTaskUpdates` tables), `lib/data/db/check_in_dao.dart` (calendar month summary query: first image per day + dominant mood), `lib/data/db/task_dao.dart`, `lib/data/models/task.dart`, `lib/data/repositories/check_in_repository.dart`, `lib/data/repositories/task_repository.dart`.
- Regenerate `.g.dart` via `dart run build_runner build`.
- Ensure deleting/editing a check-in's task updates **recomputes canonical task status/completion date** from remaining latest update row (falling back to `todo`).
- **Tests:** `test/migration_and_tasks_test.dart` — opens a real raw `v1` SQLite schema seeded with check-ins (no `image_path`, no task tables), upgrades via `AppDatabase` (`schemaVersion = 2`), asserts every existing row survives intact (`imagePath == null`, `taskUpdates == []`, all text/mood/timestamps/dates preserved), plus `tasks` CRUD, linking multiple tasks per check-in, check-in deletion reverting task status, and calendar month summary (first photo of day + dominant mood tie-break).
- **Commit:** `feat(data): bump drift schema to v2 for images and task updates` → push to branch.

### Slice 6.2 — Native Android Media Picker & Camera Service
- Files: `android/app/src/main/kotlin/com/injo/app/MainActivity.kt` (add `com.injo.app/media_picker` with `pickImageFromGallery` + `captureImageFromCamera`, `inJustDecodeBounds` downsample to `≤ 1600 px`, `ExifInterface` rotation, JPEG `85%`, save to `filesDir/checkin_images/<uuid>.jpg`), `android/app/src/main/AndroidManifest.xml` (`FileProvider` declaration), `android/app/src/main/res/xml/file_paths.xml`, `lib/data/services/image_attachment_service.dart`.
- Provide safe file-deletion helper for orphaned images on replace/remove/delete.
- **Tests:** Unit tests for `ImageAttachmentService` (mock `MethodChannel`, cancel returns `null`, delete removes file safely when present / ignores missing file).
- **Commit:** `feat(media): add native android gallery and camera image channel` → push to branch.

### Slice 6.3 — Check-in Image Attachment, Circular Punch & Full-Screen Viewer
- Files: `lib/features/checkin/widgets/image_viewer_screen.dart` (`InteractiveViewer` `1×–4×` pinch zoom, dark scrim, Hero animation, close `×`), `lib/core/widgets/timeline_entry_tile.dart` (optional right-side `48×48 dp` circular photo punch with independent tap handler + optional task status pills slot), `lib/features/checkin/checkin_screen.dart` (`Add photo` chip, Take photo / Choose from gallery sheet, circular preview with remove/replace, orphan cleanup on save/delete), `lib/features/today/today_screen.dart` (pass `imagePath` + tap viewer route).
- **Tests:** Widget tests verifying circular punch renders when `imagePath` is set, tapping punch opens `ImageViewerScreen` (not Edit mode), tapping entry text still opens Edit mode, and removing image clears preview.
- **Commit:** `feat(checkin): add photo attachment, circular punch, and image viewer` → push to branch.

### Slice 6.4 — Todos Tab & 5-Tab Navigation Shell
- Files: `lib/core/widgets/nav_icons.dart` (add `InjoNavIconType.todos` crisp minimal checklist icon), `lib/core/router/app_router.dart` (reorder to **5 tabs**: `Today · Todos · Review · History · Settings`, compact `11–12 sp` labels), `lib/features/todos/todos_screen.dart` (`In progress`, `To do`, `Completed today`, collapsible `Earlier completed`, `+ Add task` floating pill, **zero direct status checkboxes**), `lib/features/todos/widgets/task_editor_sheet.dart` (create/rename/delete sheet with gentle `#task` reminder).
- **Tests:** Update `widget_test.dart` for 5-tab navigation + add `test/todos_test.dart` (empty state, add task, edit/rename, delete, verify no direct status toggle control exists).
- **Commit:** `feat(todos): add read-only status todos tab and 5-tab navigation shell` → push to branch.

### Slice 6.5 — `#task` Inline Picker in Composer & Timeline Status Pills
- Files: `lib/features/checkin/widgets/task_picker_panel.dart`, `lib/features/checkin/checkin_screen.dart` (detect `#task` token or `#task` chip tap, display `todo`/`inProgress` tasks with `In progress` / `Done` toggles, allow multi-task updates, allow submit with non-empty text **or** ≥ 1 staged task update, removable staged pills), `lib/core/widgets/timeline_entry_tile.dart`, `lib/features/today/today_screen.dart`.
- **Tests:** Widget tests covering typing `#task` → marking 2 tasks (`In progress` + `Done`) → verifying status updates on `Todos` tab and pills render on `Today` → editing/deleting check-in reverts task status cleanly.
- **Commit:** `feat(checkin): add #task inline picker and task status pills` → push to branch.

### Slice 6.6 — History Story-Style Circular Calendar & `/day/:date` Detail Screen
- Files: `lib/features/history/widgets/calendar_month_page.dart` (centered `MMMM yyyy`, `Sun–Sat` header, 7-column circular day grid: photo + mood ring / elevated day number + mood ring / faint uncircled empty day / today highlight), `lib/features/history/history_screen.dart` (empty state, swipeable month `PageView` earliest→current with onboarding-style pagination dots or compact counter pill for `>12` months), `lib/features/history/day_detail_screen.dart` (`/day/:date` reverse-chron mood-gradient thread with photo punches, task pills, tap-to-edit, and `Review` button pushing `/review/:date`), `lib/core/router/app_router.dart`.
- **Tests:** `test/history_calendar_test.dart` — empty state, month grid alignment, photo-day vs text-only-day vs empty-day rendering, tapping day opens `/day/:date`, pushing `/review/:date`, and editing an entry from Day Detail.
- **Commit:** `feat(history): replace scrolling archive with story-style calendar and day detail` → push to branch.

### Slice 6.7 — Markdown Export/Import v2 Compatibility & Full Verification
- Files: `lib/data/services/markdown_export_service.dart` (append optional indented `- *Task:* ...` and `- *Image:* ...` lines), `lib/data/services/markdown_import_service.dart` (cleanly ignore optional metadata lines without polluting note body while preserving full v1 compatibility).
- Run full `flutter analyze`, `flutter test`, and `flutter build apk --debug` (plus `adb` install & hands-on QA on `CPH2613` once connected).
- Update `docs/Progress.md` and `README.md` (document v1.1 features once user approves merging).
- **Commit:** `feat(data): support v2 markdown metadata and verify v1.1 branch` → push to branch.

---

## Phase 7 — v1.2 Features & QoL (Branch: `feat/v1.2-review-backup-lock-qol`)

> **Branch rule:** All slices below commit and push to `origin/feat/v1.2-review-backup-lock-qol`. Do **not** merge to `main` until the user approves.  
> **Dependencies rule:** Zero new Flutter packages (uses native Android `ZipOutputStream`/`ZipInputStream` + `BiometricPrompt`/`KeyguardManager` `MethodChannel`s).

### Slice 7.1 — Haptic Whispers & Inline Quick-Create in `#task` Picker
- Add `HapticFeedback.selectionClick()` on mood icon selection, `#task` pill toggle, and `InjoSwitch` flip.
- Add inline `+ New task` row inside `TaskPickerPanel` so users can add a task without leaving the Check-in composer.
- **Commit:** `feat(ux): add light haptics and inline quick-create in #task picker` → push.

### Slice 7.2 — Swipe-to-Delete with Undo SnackBar (Tasks & Check-ins)
- Add end-to-start `Dismissible` swipe-to-delete on task rows (`TodosScreen`) and check-in rows (`TodayScreen`, `DayDetailScreen`), with an `Undo` SnackBar that losslessly restores the deleted item (and linked task updates / deferred photo deletion).
- **Commit:** `feat(ux): add swipe-to-delete with lossless undo snackbar` → push.

### Slice 7.3 — Day Detail Navigation Arrows & Horizontal Swipe
- Add `watchActiveLocalDates()` to `CheckInDao`/`CheckInRepository`.
- Update `DayDetailScreen` (`/day/:date`) with `PageView` across active days + quiet `‹` / `›` header arrows and live `Review` target tracking.
- **Commit:** `feat(history): add day-to-day swipe and arrows on Day Detail` → push.

### Slice 7.4 — Weekly & Monthly Review (`Day · Week · Month`)
- Add range queries for check-ins and tasks completed in `[startLocalDate, endLocalDate]`.
- Add `Day · Week · Month` segmented toggle on `ReviewScreen`, period steppers (`‹` / `›`), daily mood-dot strip, blended mood bar, total check-ins, active days, and tasks completed.
- **Commit:** `feat(review): add weekly and monthly review modes` → push.

### Slice 7.5 — Full Backup & Restore (`.zip` with Photos + Tasks)
- Native Android `com.injo.app/backup` channel (`ZipOutputStream`/`ZipInputStream` + SAF create/open + zip-slip protection) and Dart `BackupService` (JSON v2 merge restore with deduplication, image remapping, and status recomputation).
- Wire `Backup (.zip)` and `Restore (.zip)` under `Settings → Your data`.
- **Commit:** `feat(backup): add local zip backup and restore with photos and tasks` → push.

### Slice 7.6 — App Lock (Biometric / Device PIN) & Full Verification
- Native Android `com.injo.app/auth` channel (`BiometricPrompt` / `KeyguardManager` fallback), `appLockEnabled` setting, `AppLockGate` overlay on cold start & resume, and `Settings → Privacy → App lock` switch.
- Full `flutter analyze`, `flutter test`, debug APK build, and in-place `adb install -r` QA on `CPH2613`.
- **Commit:** `feat(security): add biometric/PIN app lock and verify v1.2 branch` → push.
