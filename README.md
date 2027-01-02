<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/injo_mascot_dark.png" />
    <source media="(prefers-color-scheme: light)" srcset="assets/images/injo_mascot_light.png" />
    <img alt="Injo mascot" src="assets/images/injo_mascot_light.png" width="112" />
  </picture>
</p>

<h1 align="center">Injo</h1>

<p align="center">
  Minimal, offline-first check-in journaling for Android.
</p>

<p align="center">
  <a href="https://github.com/1hp-Ronit/Injo/releases/latest">
    <img alt="Latest Release" src="https://img.shields.io/github/v/release/1hp-Ronit/Injo?style=flat-square&color=4FC7A1" />
  </a>
  <img alt="Platform" src="https://img.shields.io/badge/platform-Android-343331?style=flat-square" />
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47-343331?style=flat-square&logo=flutter&logoColor=white" />
  <img alt="Offline first" src="https://img.shields.io/badge/offline-100%25-343331?style=flat-square" />
</p>

---

**Injo** is a quiet space to pause between tasks, jot down a line or two, and optionally log how you feel. No accounts, no cloud sync, no paywall, no analytics — everything stays on your device.

## Download

Grab the latest APK from [GitHub Releases](https://github.com/1hp-Ronit/Injo/releases/latest) (`Injo-v1.2.0.apk`) and install it on your Android device (allow *Install unknown apps* if prompted).

> Release APKs are signed with a debug keystore so updates install cleanly in-place over prior sideloaded versions without losing data.

## Features

- **Low-friction check-ins** — One tap opens a keyboard-ready composer with context-aware prompts, optional 5-point mood scale (`Awful`, `Low`, `Okay`, `Good`, `Great`), light haptic feedback, and swipe-to-delete with lossless **Undo**.
- **Compressed local photos** — Attach one photo per check-in via camera or gallery (compressed to `<= 1080 px` adaptive WebP targeting `<= 180 KB`). Appears as a circular punch on the right that expands into a full-screen zoomable viewer.
- **Persistent Todos via `#task`** — Keep a calm, card-grouped task list with progress summary on the **Todos** tab. Status updates (`In progress` / `Completed`) happen strictly inside check-ins by typing `#task` (or tapping the `#task` chip) — including inline quick-create for new tasks.
- **Mood-gradient timelines** — Node colors reflect each entry’s mood (or your theme accent when untagged). Connecting lines render smooth linear gradients along vertical threads in **Today** and **Day Detail**, and across the horizontal **Review** timeline.
- **Day · Week · Month Review** — Continuous active-hour axis for today, plus weekly (7-day dot strip) and monthly (vertical mood ribbon) views showing blended mood distributions, check-ins, active days, and tasks completed.
- **Story-style circular History calendar** — Swipeable monthly grid showing each day’s first photo (or day number) inside a mood-colored ring. Tap any day to open **Day Detail** with horizontal swipe and `‹` / `›` navigation across active days.
- **10 themes + custom color scheme** — `System`, `Light`, and `Dark` modes across 10 WCAG AA-verified palettes (`Paper`, `Sage`, `Dusk`, `Ocean`, `Clove`, `Clay`, `Moss`, `Amber`, `Slate`, `Rose`), plus a **Custom** HSV/hex picker for separate Dark and Light background + accent colors with live preview and contrast safeguards.
- **Biometric / Device PIN App Lock** — Optional **App lock** under `Settings → Privacy` using Android’s native `BiometricPrompt` (with device credential fallback) on cold start and resume.
- **Full `.zip` Backup & Restore + Markdown Export/Import** — Save and merge-restore check-ins, tasks, and photos in one local `.zip` archive, or export/import readable `.md` files via Android’s native document picker.
- **Gentle local reminders** — Optional start-of-day nudge (skipped if you’ve already checked in), end-of-day look-back, and configurable interval reminders (`60`, `90`, `120`, or `180 min`) inside your configured day window.

## Markdown Format

```markdown
# Injo Journal

## Tuesday, 29 December 2026

- **21:37** — Wrapped up the outline, heading for a walk.
- **18:10** *(Great)* — Fixed the timeline gradient seam.
```

Import supports both `EEEE, d MMMM yyyy` and `yyyy-MM-dd` date headings, 12-hour and 24-hour timestamps, optional mood labels, and indented multi-line notes.

## Privacy

- **100% offline-first:** Check-ins are stored locally in SQLite via Drift; preferences live in `SharedPreferences`.
- **Zero tracking:** No accounts, ads, subscriptions, analytics, or runtime network calls.
- **Minimal permissions:** `POST_NOTIFICATIONS` (optional reminders), `RECEIVE_BOOT_COMPLETED` (restore reminders after reboot), and `USE_BIOMETRIC` (optional App lock). Camera capture delegates via Android `FileProvider` with no `CAMERA` permission required.

## Tech Stack

- **Framework:** Flutter `3.47.6` (Dart `3.13.5`), Android-only (`com.injo.app`)
- **State & routing:** Riverpod (`flutter_riverpod`) and `go_router`
- **Storage:** Drift (SQLite) and `shared_preferences`
- **Notifications & export:** `flutter_local_notifications`, `timezone`, `flutter_timezone`, `path_provider`, `share_plus`, plus a native Android `ACTION_OPEN_DOCUMENT` `MethodChannel` for Markdown import
- **Typography:** Bundled `Newsreader` (serif prompts & onboarding titles) and `Inter` (UI, body, and tabular figures)
- **Theme picker:** `flutter_colorpicker` with custom contrast derivation (`CustomThemeBuilder`)
- **Links:** `url_launcher` (external links in `Settings → About`)

## Project Structure

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── router/app_router.dart
│   ├── theme/          # InjoPalette, 10 presets, typography, CustomThemeBuilder
│   ├── utils/          # MoodGradient helpers, OS 12h/24h time formatting
│   └── widgets/        # InjoSwitch, PillButton, MoodIcon, NavIcon, TimelineEntryTile
├── data/
│   ├── db/             # Drift table & DAO (+ generated .g.dart)
│   ├── models/         # Mood enum & AppSettings
│   ├── repositories/   # CheckInRepository, SettingsRepository, midnight rollover
│   └── services/       # NotificationService, MarkdownExportService, MarkdownImportService
└── features/
    ├── onboarding/
    ├── today/
    ├── checkin/
    ├── review/
    ├── history/
    └── settings/
```

## Build From Source

```bash
# Install dependencies
flutter pub get

# Generate Drift database code (if modifying tables/DAOs)
dart run build_runner build

# Static analysis & tests
flutter analyze
flutter test

# Build release APK
flutter build apk --release
```

The release APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

## Developer

Built by **Ronit Kumar** ([@1hp-Ronit](https://github.com/1hp-Ronit)) — Pune, Maharashtra.

See [`SPEC.md`](SPEC.md) for the full design specification, [`docs/implementationPlan.md`](docs/implementationPlan.md) for the phase-by-phase build plan, and [`docs/Progress.md`](docs/Progress.md) for the delivery log.
