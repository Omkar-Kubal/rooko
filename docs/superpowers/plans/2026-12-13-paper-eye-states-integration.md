# Paper eye states integration brief (for Codex)

**Branch:** `feat/paper-app-icon` (do not push, do not commit unless the user asks).
**Date:** 2026-12-13. **Design approved by the user:** canvas board "Paper eye states" (take 2, hypnosis).

## Goal

Replace the pink Rook art on Rooko's **small Android surfaces** with the new Paper eye states:
the floating counter and the feed pause screen. The full pink Rook stays everywhere else
(Today, Progress, onboarding, welcome overlay, Rive files). This is a hybrid the user chose.

## The approved states

The count states tell one story: the feed slowly hypnotises Rook. The shine fades, then a spiral grows.

| Band | Existing enum | New art | Look |
|---|---|---|---|
| 0–49 | `READY` | `rook-eyes-bright` | Logo eyes, big shine |
| 50–99 | `STRAINED` | `rook-eyes-locked-in` | Pupils centred, shine shrinks, lids start to lower |
| 100–149 | `INJURED` | `rook-eyes-glazed` | No shine, lids half down |
| 150–199 | `QUEASY` | `rook-eyes-drifting` | Pupils out of sync, first spiral ring |
| 200+ | `VOMITING` | `rook-eyes-spiral` | Full spirals |

Other marks:

| Surface | New art |
|---|---|
| Pause screen, Sleep routine | `rook-eyes-sleep-routine` (crescent-moon pupils) |
| Pause screen, Daily count limit | `rook-eyes-daily-limit` (pause bars in pupils) |
| Not wired now | `rook-eyes-recovering`, `rook-eyes-victorious`, `rook-eyes-not-watching` |

The last three are exported for later surfaces (notification, widgets). Do not wire them.

## Source assets (already exported, do not redraw)

- `assets/brand/paper/eye-states/rook-eyes-<name>.svg`: viewBox `64 98 384 184` (about 2.09:1), transparent.
- `rook-eyes-<name>-512.png` (512×245) and `-1024.png` (1024×490): RGBA, transparent.
- Generator: `tool/rook_art/export_eye_states.py`. Rerun it to regenerate; it renders PNGs with headless Edge.
- Black and white only. No backdrop, tile or shadow may be added behind the art anywhere.

## Tasks

### 1. Floating counter (`FloatingCounterOverlay.kt`, `RookCountPose.kt`)

- Keep the enum names and `fromCount` bands unchanged; the bands are product rules.
- Point `pngAsset` / `svgAsset` at the eye-state files. The overlay reads them from
  `flutter_assets/...`, so the path prefix changes from `assets/rook/` to
  `assets/brand/paper/eye-states/`. Move the prefix into the enum or a helper so both are correct.
- Add `assets/brand/paper/eye-states/` to `pubspec.yaml`. A directory entry does not include
  subfolders, so the existing `assets/brand/paper/` entry is not enough.
- Bundle only the SVGs and `-512.png` files the app uses if the asset list can be narrowed;
  otherwise the whole folder is acceptable (the files are small).
- **Layout:** the art is now wide (about 2.09:1), not square. Size the art view by width,
  keep its aspect ratio (`FIT_CENTER` or a computed height), and re-check:
  - the count badge stays centred, close beneath the eyes;
  - the 48 dp dismiss target stays at the upper-right edge of the art, and its visible X circle
    just touches the art without covering an eye (PRD floating counter rules, SRS FR-050);
  - the first-display position stays top centre;
  - the overlay's touch area does not grow into a transparent dead zone wider than the art.
- Keep the SVG-first, PNG-fallback order. Keep content descriptions; update them to say
  "Rook's eyes at today's count" if a description names the pose.

### 2. Pause screen (`SleepRoutinePauseOverlay.kt`)

- Sleep routine active (`until != null`): show `rook-eyes-sleep-routine`.
- Daily count limit only: show `rook-eyes-daily-limit`, **not** the count pose.
  Keep the existing rule that Sleep routine wins when both are active.
- Add drawables: `drawable-nodpi/rooko_eyes_sleep_routine.png` and
  `drawable-nodpi/rooko_eyes_daily_limit.png`, from the `-1024.png` exports.
- Remove the bubble animation (`rooko_sleep_routine_bubble`, `bubbleOverlayView`): it belongs to
  the pink pose. Delete `countPoseResource`, the five `rooko_count_*.png` drawables,
  `rooko_sleep_routine.png` and `rooko_sleep_routine_bubble.png` if nothing else references them
  (grep first).
- The artwork box is 212 dp square today. Make it about 212 dp wide with the eyes' aspect ratio,
  so no tall empty area is left above or below the eyes.
- Content descriptions: "Rook resting" stays for Sleep routine; use "Rook's eyes paused" for the
  daily limit.

### 3. Leave alone

- `assets/rook/` pink art, `.riv` files and SVG fallbacks: Today, Progress, onboarding and the
  welcome overlay still use them.
- Count bands, Rook state selection, Daily count limit logic, Sleep routine logic, permissions,
  Analytics, and any privacy behaviour.
- The user's uncommitted edits in `AGENTS.md`, `context.md`, `docs/PRD.md`, `docs/SRS.md`,
  `progress.md`, `docs/superpowers/plans/2026-12-12-pause-for-payments.md`, `reports/` and
  `research_notes/`. Add to those files only; never revert or reformat other lines.

### 4. Docs

- `docs/PRD.md` and `docs/SRS.md` (FR-050, FR-059, PR-08 and the Rook art lines): the floating
  counter uses five static transparent **Paper eye-state** images for the five count bands;
  the pause screen uses the Sleep routine and Daily limit eye marks. Name the five new states.
- `AGENTS.md`: change "The floating counter uses static transparent images for the five count
  poses" to say they are Paper eye-state images, and that the pause screen uses eye marks.
  This is an art change, not a privacy-rule change.
- `context.md`: one line for the decision (hybrid: eye states on small surfaces, pink Rook in
  main screens; approved 2026-12-13). `progress.md`: what changed and what was verified.

## Tests and checks

- `RookCountPoseTest`: keep the band test; add one asserting each pose's SVG and PNG names
  are the `rook-eyes-*` files above.
- Add a unit test or build check that every asset path in `RookCountPose` exists in the
  bundled assets (or under `assets/brand/paper/eye-states/` in the repo).
- `flutter analyze`, `flutter test`, and `./gradlew :app:testDebugUnitTest` (Windows: set
  `JAVA_TOOL_OPTIONS=-Dorg.sqlite.tmpdir=<a user temp folder>` if Room KSP fails in `C:\WINDOWS\TEMP`).
- Build a debug APK.
- **Device or emulator, light and dark feeds:** floating counter at counts 12, 64, 118, 172 and
  230 (each band), dismiss X placement, badge spacing, drag. Pause screen for Sleep routine and
  for the daily limit. Check the eyes read on a bright and a dark reel with no backdrop.
- Report anything not checked.

## Done means

The floating counter and pause screen show the eye states above, transparent, correctly laid
out; the pink Rook is unchanged everywhere else; tests and analyze pass; docs updated; nothing
committed or pushed.
