# Injo
Spec: SPEC.md
Plan: docs/implementationPlan.md
Progress: docs/Progress.md
Remote: https://github.com/1hp-Ronit/Injo.git
Active branch: `main` (create feature branches for new work; merge into `main` only when the user approves)
Stack: Flutter 3.47.6 (Dart 3.13.5), Android-only (`com.injo.app`), Drift (SQLite), Riverpod, go_router, SharedPreferences, local notifications, url_launcher, Markdown export/import, native Android MethodChannels (document/media picker & camera)
SDKs: Flutter `/mnt/storage/development/flutter/bin/flutter`, Android `/mnt/storage/Android/Sdk`
Run checks: `/mnt/storage/development/flutter/bin/flutter analyze` and `/mnt/storage/development/flutter/bin/flutter test`
Build: `/mnt/storage/development/flutter/bin/flutter build apk --debug`
Rules:
- Plan before coding; build one phase/slice at a time
- No new libraries without asking (beyond packages already listed in SPEC.md §6.2)
- Write unit/widget tests for each slice; run in an Android emulator or device when UI/runtime behavior needs verification
- After each passing slice: update `docs/Progress.md` (and `docs/implementationPlan.md` if needed), commit, and push to the active branch on `origin` (`https://github.com/1hp-Ronit/Injo.git`)
- Never merge feature branches into `main` until the user confirms they are happy with the changes
- Reset context often: start each fresh session by reading `AGENTS.md`, `docs/implementationPlan.md`, and `docs/Progress.md`
- No paywall, accounts, analytics, or runtime network calls; offline-first only
- Never refer to Injo as an "interstitial journaling" app anywhere in code, UI, or docs
