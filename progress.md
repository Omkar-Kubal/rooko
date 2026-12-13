# Rooko project progress

## Version status

- **Version 1: complete (2026-12-12).** Final v1 build `1.0.1+2`, tagged `v1.0.1`. Release summary: [docs/release/README.md](docs/release/README.md). The full v1 work log, including QA evidence links, moved to [docs/history/v1-progress.md](docs/history/v1-progress.md).
- **Version 2: in development** on branch `release/rooko-2.0.0`, version `2.0.0+3` (2026-12-12). All new work ships as version 2. Add v2 entries below, newest first.

## Paper icon integration (2026-12-13) — implemented, visual checks partly open

- Implemented the approved Paper app logo across Android legacy/adaptive launcher icons, light/dark splash, Flutter onboarding/Today welcome/Settings About logo placements, Play icon, and web/PWA icons. Added the adaptive monochrome layer and a small monochrome resource for the later payments-pause notification and Quick Settings tile; no notification or tile behavior was added. Masters: `assets/brand/paper/`; PNG export: `tool/rook_art/export_paper_platform.py`. Plan: [docs/superpowers/plans/2026-12-13-paper-icon-integration.md](docs/superpowers/plans/2026-12-13-paper-icon-integration.md).
- Verification: `flutter analyze` exited 0 with three existing Rive deprecation infos; `flutter test` passed all 271 tests; `flutter build apk --debug` succeeded after setting `JAVA_TOOL_OPTIONS=-Dorg.sqlite.tmpdir=C:/Users/omkar/AppData/Local/Temp` because Room KSP could not execute files in `C:\WINDOWS\TEMP`. The APK installed on the `RookoSleepRoutineApi36` emulator (API 36). Circular launcher, light/dark splash, and onboarding preview tile were visually checked there. The adaptive foreground's alpha pixels fit within radius 103.2 px of the 432 px master, inside the 132 px safe radius.
- Themed home-screen shortcut rendered correctly on the API 36 emulator after enabling Themed icons. An emulator-only local preference fixture then opened Today first-run welcome and Settings About; both Paper placements rendered correctly. A real squircle launcher mask remains unchecked, though the foreground fits well inside the Android safe circle. `git diff --exit-code -- assets/rook/` and `git status` for `rooko_count_*` confirmed no mascot or floating-counter pose changes. Runtime sources and `pubspec.yaml` no longer reference the old logo; the unused historical `assets/rook/rook-app-mark.svg` still references it, so the old PNG remains untouched.
- Real device check (OnePlus CPH2565, Android 15, debug APK, 2026-12-13):
  - These looked correct: the squircle launcher icon in the app drawer, the light splash, the onboarding logo in light and dark, Today with the pink Rook unchanged, and the Settings About tile in light and dark.
  - The dark splash showed a defect: its black rings and pupils vanished on the black background, so the eyes read as white crescents.
  - Fix: a white icon background on the dark splash. `values-night/colors.xml` gains `splash_icon_background` (#FFFFFF), and `values-night/styles.xml` and `values-night-v31/styles.xml` set `windowSplashScreenIconBackgroundColor` to it. The new `drawable-night/launch_background.xml` puts a 216 dp white circle behind `rook_splash_logo` for the legacy launch window.
  - After the fix, the dark splash shows the eyes on a white tile; OnePlus masks the icon background as a squircle. The light splash is unchanged.
  - Not checked on the device: the Today first-run welcome overlay (onboarding was completed through a debug preference), themed icons (OnePlus uses its own icon theming), and the pre-Android 12 legacy launch window.
- `playstore/feature-graphic.png` and all eight phone screenshots were left unchanged. Visual inspection found pink Rook mascot art in them, but no old app-logo placement.

## Version 2 start (2026-12-12)

- Created `release/rooko-2.0.0` from `main` at tag `v1.0.1` and bumped `pubspec.yaml` to `2.0.0+3`.
- In-app release notes (`local_release_notes.dart`) and `playstore/whats-new.md` still describe 1.0.1; replace both before the v2 release build.

## Repository cleanup and v1 close-out (2026-12-12)

- Moved `rooko-plan.md` to `docs/release/v1-launch-plan.md`, `docs/mockups/` to `docs/design/mockups/`, `docs/help-and-diagnostics-plan.md` to `docs/superpowers/plans/`, and Rook art generators to `tool/rook_art/` (repo-root paths updated). Moved `test/rook_static_frames_test.dart` to `test/features/today/`.
- Deleted the one-off `tool/qa/` Rook asset tests; their generated assets are in `assets/rook/` and their results remain in `docs/qa/2026-11-14-rook-*` and the v1 log. Git history keeps the files.
- Deleted local untracked build output, temp folders, logs, device screenshots and zip archives. `screen-recordings/` stays local and ignored except its README.
- Merged `release/rooko-1.0.0` into `main` (keeping this branch's tree over the older remote hashtag-shelf commit, whose content it already contains).

## Open items carried into version 2

- Play real-time developer notifications are not enabled (Monetisation setup); needs the user's go-ahead.
- REC-CODEX and REC-SS-NOTION recordings remain pending (`screen-recordings/README.md`).
- Counter accuracy: estimated counter only; no validated exact-version profiles.
