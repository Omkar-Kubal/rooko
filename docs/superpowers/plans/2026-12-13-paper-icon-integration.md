# Paper icon integration (Codex handoff)

**Decision (user, 2026-12-13):** Rooko's new app logo is **Paper**: Ready Rook's eyes, black on white. It replaces the old brain app logo everywhere the logo appears. The pink Rook mascot is **unchanged**: every Rook state SVG, PNG and Rive file, and the five floating-counter poses, stay exactly as they are.

Design reference: the "Paper and Line icon kit" board in the Rooko v2 design canvas (Paper column only).

Read `AGENTS.md`, `context.md` and `progress.md` first and follow them. Work on branch `release/rooko-2.0.0`. Do not commit; leave changes for the user to review.

## Source assets (already in the repo)

All outputs come from one geometry in `tool/rook_art/export_paper_icon.py` (re-run it if you need another size). Files in `assets/brand/paper/`:

| File | Use |
|---|---|
| `rooko-paper-play-512.png` | Play Console store icon, 512 × 512, no alpha |
| `rooko-paper-icon.svg`, `rooko-paper-icon-1024.png` | full white tile with eyes (in-app logo tile, web icons) |
| `rooko-paper-eyes.svg`, `rooko-paper-eyes-1024.png` | bare eyes on transparent |
| `rooko-paper-foreground.svg`, `rooko-paper-foreground-432.png` | adaptive icon foreground, 108 dp layer, eyes inside the 66 dp safe circle |
| `rooko-paper-monochrome.svg`, `rooko-paper-monochrome-432.png` | adaptive monochrome layer (rings and pupils only) |
| `rooko-paper-stat.svg` | 24 dp white-on-transparent small icon |

## Tasks

1. **Launcher icon (adaptive).**
   - Convert `rooko-paper-foreground.svg` to a vector drawable `res/drawable/ic_launcher_foreground.xml` (or regenerate the `mipmap-*/ic_launcher_foreground.png` set from the 432 px master).
   - Convert `rooko-paper-monochrome.svg` to `res/drawable/ic_launcher_monochrome.xml`.
   - In `mipmap-anydpi-v26/ic_launcher.xml`, keep background and foreground, and add `<monochrome android:drawable="@drawable/ic_launcher_monochrome" />` so Android 13+ themed icons work.
   - Set `ic_launcher_background` in `values/colors.xml` to `#FFFFFF`. The old value is `#FFF0F2`.
   - Regenerate the legacy `mipmap-{mdpi..xxxhdpi}/ic_launcher.png` files (48/72/96/144/192 px) from `rooko-paper-icon-1024.png`.
   - Replace `drawable-nodpi/rook_app_icon_foreground.png` if anything still references it, or delete it if nothing does.

2. **Splash.**
   - Android 12+: the splash places `windowSplashScreenAnimatedIcon` in a 240 dp box masked to a 160 dp circle.
   - Replace `drawable-nodpi/rook_splash_icon_foreground.png`, or point the four `styles.xml` files (`values`, `values-night`, `values-v31`, `values-night-v31`) at a new vector. The eyes must sit inside the inner 2/3 circle.
   - Pre-12: replace `drawable-mdpi/rook_splash_logo.png`, used by both `launch_background.xml` files, with the bare eyes.
   - Keep `splash_background`: `#FFFFFF` light, `#000000` night. On black, the white whites of the eyes still read.

3. **Notification and Quick Settings small icon.**
   - Add `res/drawable/ic_stat_rooko.xml` from `rooko-paper-stat.svg`: 24 dp, white, single colour.
   - Pause for payments (SRS FR-081, plan `2026-12-12-pause-for-payments.md`) will use it for its reminder notification and its Quick Settings tile.
   - Do not add notifications, permissions or a tile in this task. Only the resource.

4. **In-app logo.** `assets/rook/rook-app-logo-transparent.png` is the old logo. Replace each use with the Paper icon tile (`rooko-paper-icon-1024.png`, rounded with `AppRadii.card`) or the bare eyes:
   - `lib/features/onboarding/onboarding_screens.dart` (`_rookLogoAsset`, onboarding welcome): use the tile.
   - `lib/features/settings/settings_screen.dart` (about card, about line 772): use the tile.
   - `lib/features/today/welcome_overlay.dart` (about line 133): use the bare eyes.
   - Register `assets/brand/paper/` in `pubspec.yaml`.
   - Keep `excludeFromSemantics`/labels as they are.
   - Remove the old PNG only if nothing references it afterwards.
   - Do **not** touch any Rook state art, `rook_state.dart`, Rive files or `rooko_count_*` drawables.

5. **Store and web.**
   - Replace `playstore/icon-512.png` with `rooko-paper-play-512.png`.
   - Regenerate `web/favicon.png` and `web/icons/Icon-{192,512}.png` plus the maskable versions from the tile. Maskable icons keep the eyes inside the central 80 %.
   - Leave `playstore/feature-graphic.png` and the phone screenshots alone. Note in `progress.md` that they still show the old logo, if they do.

6. **Docs.**
   - Record the decision in `context.md`: the app logo is Paper, the pink Rook mascot is unchanged, and the masters live in `assets/brand/paper/` and come from `tool/rook_art/export_paper_icon.py`.
   - Update `progress.md` with what changed and how it was verified.
   - Do not edit the PRD, SRS or the privacy rules in `AGENTS.md`.

## Verification

- `flutter analyze` and `flutter test` pass.
- `flutter build apk --debug` succeeds (or Gradle `assembleDebug`). Then install and check:
  - The launcher icon in circle and squircle masks.
  - The themed icon on Android 13+, with the Settings > Wallpaper > Themed icons switch on.
  - The splash in light and dark mode.
  - Onboarding welcome, the Today welcome overlay, and Settings > About.
- `git grep rook-app-logo-transparent` returns only history or docs, or nothing.
- Confirm that no file under `assets/rook/` changed and that the five `rooko_count_*` drawables are unchanged.
