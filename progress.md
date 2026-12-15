# Rooko project progress

## Version status

- **Version 1: complete (2026-12-12).** Final v1 build `1.0.1+2`, tagged `v1.0.1`. Release summary: [docs/release/README.md](docs/release/README.md). The full v1 work log, including QA evidence links, moved to [docs/history/v1-progress.md](docs/history/v1-progress.md).
- **Version 2: in development** on branch `release/rooko-2.0.0`, version `2.0.0+3` (2026-12-12). All new work ships as version 2. Add v2 entries below, newest first.

## Version 2 scope closed (2026-12-15) — release in progress

- User decision: v2 ships with only the Paper logo, the eye states and Pause for payments. No creator features. After v2, Rooko gets crash and policy fixes only.
- User decision: ship without the Google Pay India device check, because the device is not available yet. Store and in-app copy make no promise that payments are fixed.
- Store graphics: the pink brain was replaced by the eye states in seven phone screenshots and the feature graphic, edited directly in the PNGs. The Claude Design source canvases still show the brain. Listing text and release notes updated.
- Verification: `flutter analyze` one known Rive info; `flutter test` 280 passed, and the settings tests passed again after the notes change; `gradlew :app:testDebugUnitTest` passed. API 36 emulator: the pause sheet buttons now sit at the right edge.
- PR 1 merged into `release/rooko-2.0.0`. The first release build failed lint because `splash_icon_background` existed only in `values-night`; a base value fixed it.
- Signed bundle `build/app/outputs/bundle/release/app-release.aab`, `2.0.0 (3)`, 99.7 MB, upload key verified. Build command: `flutter build appbundle --release --dart-define-from-file=dart_defines.json`. The matching x64 release APK launched on the API 36 emulator, and the Quick Settings tile switched tracking off with no crash.
- Next: upload the bundle, release notes, listing text and graphics in Play Console, then send for review. Not uploaded yet.

## Pause for payments (2026-12-14) — built, checked on the emulator; Google Pay check open

- Built on branch `feat/payment-pause` (from `feat/paper-app-icon`), following [the plan](docs/superpowers/plans/2026-12-12-pause-for-payments.md) and SRS FR-081.
  - Kotlin: `PaymentPauseStore`, `PaymentPauseController`, `PaymentPauseNotifier`, `PaymentPauseDestination`, `PaymentPauseTileService`, and the `ic_payment_pause_tile` glyph. The manifest gains `POST_NOTIFICATIONS` and the tile service.
  - Bridge: `paymentPaused` in the tracking snapshot. It is true only while the service is disabled, so a stale flag never shows. New methods: `pauseForPayment`, `requestNotificationPermission`, `openPaymentPauseSettings`.
  - Flutter: a Settings row under Tracking, shown only while the service runs. The first pause shows a one-line reason sheet, and Continue asks for the permission. A Today "Paused for payment" card replaces the access wall and banner, with Rook in Ready.
- Change from the plan: Android's per-service Accessibility page (`ACTION_ACCESSIBILITY_DETAILS_SETTINGS`) is not in the public SDK and needs a signature permission. Every route opens the Accessibility list with Rooko's row highlighted instead. PRD 4.5, SRS FR-081, AGENTS.md and the plan record this.
- Verification:
  - `gradlew :app:testDebugUnitTest` passed, including 13 new payment-pause tests.
  - `flutter analyze` reports one existing Rive deprecation info.
  - `flutter test` passed all 280 tests (9 new).
  - `flutter build apk --debug` succeeded.
- API 36 emulator (`RookoSleepRoutineApi36`; service enabled with `adb settings put`):
  - Tile click: the service turned off, the flag was written, and notification 4101 was posted at importance LOW. The tile shows "Rooko paused". Tapping the paused tile or the notification opened the Accessibility list with Rooko tracking at the top.
  - Today showed the card with the Ready eyes and no wall.
  - Re-enabling the service cleared the flag and the notification.
  - Settings row on first use: the reason sheet appeared, Continue showed the system notification prompt, and Don't allow still paused with no notification. The row then hid and access showed Off.
  - The sheet buttons were left-aligned on the device; they are now aligned to the end. That fix passed widget tests but was not rechecked on the emulator.
- Open:
  - The Google Pay India check on a Play-installed build (FR-081 device evidence).
  - An Android 12 or lower check.
  - Whether OEM Settings apps (OnePlus) honour the row highlight.
  - TalkBack pass on the card and row.
- Not committed to `release/rooko-2.0.0`; branch not pushed.

## Eyes everywhere and smaller counter (2026-12-13) — implemented and checked on a phone

- User direction: replace the pink brain with the eye states everywhere in the app, animate them in Rive, add a light outline so they read on black, and shrink the floating counter to the minimum.
- Eye exports now carry a thin white outline (viewBox 384 x 196); pause drawables were refreshed from them. `tool/rook_art/build_eye_rive.py` writes the RML project `tool/rook_art/eyes_rive/`; the Rive CLI 1.14.1 build passes `--verify` and `inspect` with no problems, and headless renders of all eight poses, a mid-blink frame and the Glazed lid droop match the SVGs.
- `assets/rook/rook-eyes.riv` was published while signed in to the user's Rive account. **The CLI reported it as watermarked** (the account's plan adds the Rive splash screen). User decision 2026-12-13: keep the watermarked file as is; no plan upgrade for now. The pink Rook files stay in `assets/rook/` but are no longer bundled.
- Flutter: `RookState` maps to eye SVG/PNG marks, and `RookMascot` sets the `pose` input (default box 220 x 112; Today alone passes 140 x 72, user direction 2026-12-13). Onboarding, the story page, the paywall and the counter preview use the eyes. Floating counter: 60 x 31 dp eyes, 24 dp badge, 20 dp visible X centred on the eyes inside the 48 dp target.
- Verification: `flutter analyze` reports one info (deprecated Rive `number` input, like the earlier `boolean` inputs); `flutter test --reporter compact` passed all 271 tests.
- `gradlew :app:testDebugUnitTest` passed, including the new counter geometry assertions. A debug APK built with `ROOKO_TEST_PRO_UNLOCK=true` was installed on the OnePlus CPH2565. Today shows the Ready eyes in Rive: frames over about 8 s show the pupils glancing, and no Rive watermark was visible on Today. The floating counter in YouTube Shorts showed the small outlined eyes, badge and X, readable over the black top bar.
- Full phone pass (OnePlus CPH2565, same APK). Counts and verified days were staged in the local database; onboarding pages were opened through the saved draft. Everything was restored afterwards: prefs from a backup, staged rows deleted, both pauses off, count back to 0.
  - Today, Rive: Ready, Strained, Injured, Queasy, and Vomiting at counts 12, 64, 118, 172, and 230 all match their eye marks. Frame diffs at 230 show the spirals turning. Sleeping (dashed rings) appears with tracking access off.
  - Progress: Ready eyes on an empty day. Victorious star eyes on the Personal best card for a strictly lower verified day.
  - Floating counter, small size: all five bands correct, and three-digit counts fit the 24 dp badge.
  - Pause screens: Daily limit (pause eyes), Sleep routine alone (moon eyes), and both together (moon eyes win). All are outlined and readable on the dark card.
  - Paywall: Victorious eyes. Onboarding: counter preview, Rook intro, reveal, setup intro, all four screen-time answers (Bright, Locked in, Glazed, Drifting), the story recall avatar, the privacy bridge, the permission explanation, and the feed handoff all show the eyes.
- Open items:
  - Recovering lasts only 600 ms after a feed exit and was not caught on the phone; it is covered by the Rive render and unit tests.
  - At the very top of the screen, the counter's X sits about 5 dp below the eye centre.
  - On the permission explanation, the small lock badge sits on the right eye. The particle field on the reveal and setup pages was shaped for the old brain outline.
  - The other two paywall image sizes (56 and 112 px variants) were not opened.
- Today eye size (2026-12-14): Today now shows the eyes at 140 x 72 dp. A trial of that size on every page was reverted at the user's request, so other pages keep their own sizes. All 271 Flutter tests passed; on the phone, Today shows the smaller eyes and an empty Progress day shows the original size.
- Committed on `feat/paper-app-icon`; not pushed.

## Paper eye states on small surfaces (2026-12-13) — implemented and checked on a phone

- On `feat/paper-app-icon`, mapped the unchanged five counter bands to Bright, Locked in, Glazed, Drifting, and Spiral; the wide SVG renders first with a 512 px PNG fallback. The pause surface uses the separate Sleep routine or Daily limit eye mark, with Sleep winning when both apply. Removed its pink bubble animation and unused native pink pause/count drawables. Pink Rook remains on Today, Progress, onboarding, and welcome. See [the integration brief](docs/superpowers/plans/2026-12-13-paper-eye-states-integration.md).
- Verification: `flutter analyze` exited 0 (three existing Rive deprecation infos); `flutter test --reporter compact` passed 271 tests; `android/.\gradlew.bat :app:testDebugUnitTest --quiet` passed with `JAVA_HOME=C:/Program Files/Android/Android Studio/jbr` and `JAVA_TOOL_OPTIONS=-Dorg.sqlite.tmpdir=C:/Users/omkar/AppData/Local/Temp`; `flutter build apk --debug` succeeded and the final APK was installed on an API 36 emulator. APK inspection found all ten counter assets and both pause drawables. `git diff --exit-code -- assets/rook/` and `git diff --check` passed.
- API 36 emulator, YouTube Shorts: the first live SVG render clipped the eyes, so the renderer now sets the document to the target size before rasterizing. The rebuilt APK showed complete Ready eyes on dark and bright footage, with a centered badge close below, a top-center first position, and an X circle touching the art without covering an eye on the bright feed. Drag moved the eyes, badge, and X together; tapping the 48 dp dismiss target removed the overlay. The dark-feed capture did not establish X visibility against black, although the target dismissed on tap.
- OnePlus CPH2565 (physical), debug APK built with `--dart-define=ROOKO_TEST_PRO_UNLOCK=true`, YouTube Shorts. Today's YouTube estimated count was staged in the local Room database at 12, 64, 118, 172, and 230. The floating counter showed Bright, Locked in, Glazed, Drifting, and Spiral respectively, with the correct badge number and a visible X ring over the black top bar. The Daily count limit pause (limit 100) showed the pause-bar eyes. With Sleep routine also active, the pause showed the moon eyes under "Tonight's pause", so Sleep wins as designed. Afterwards both pauses were turned off and the staged counts were deleted.
- Contrast finding: against black (the YouTube top bar and the dark pause card), the black outer ring and black pupils merge into the background. Bright and Glazed then read as white crescents or domes. The marks have no light outline or halo; this is the same defect fixed earlier on the dark splash.
- Side observation, not caused by this change: after Return to Rooko from the pause, the Daily count limit sheet reported "Rooko Accessibility is not running." even though `dumpsys accessibility` listed the service as bound. The service had been enabled through `adb settings put`, so this may be a test artifact.
- Instagram was not checked. No source was committed or pushed.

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

## Version 2 research (2026-12-12) — in progress

- User's v2 list: Google Pay India blocks payments while Rooko's Accessibility service is on; better placement for Pro features; creator-oriented direction; replace the brain logo that resembles BrainPal.
- **Pause for payments — built 2026-12-14** (see the entry above). Spec: PRD section 4.5 / PR-20, SRS FR-081, AGENTS.md.
- **Creator direction — concepts only.** Top 3 picked: Spark + Board (Pinterest-style saves from inside a reel), Dig session (timed goal-led research), Make Mode (feed pause while creating, made vs watched on Today). Spark and Dig need the user's privacy-rule change (keep creator, caption, audio name, link, thumbnail on device); no AGENTS.md change yet. Make Mode rejected by the user 2026-12-15 (a timer, not something creators would buy); the creator direction was dropped the same day.
- **Logo — concepts only.** User wants to evolve Ready Rook. Concepts on the canvas: Spark, Director, Editor (headphones), Artist; colour test of Spark Rook in pink, sunny, mint, sky, lilac.
- **Concept canvas (private artifact):** https://claude.ai/artifact/N7DKW8arAdbdkWwc2J8NsN (logo directions, Ready Rook logo concepts, feature screens in Rooko tokens and Google Sans).
- Pro placement: still open; design once the creator features are settled enough to reserve space.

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
