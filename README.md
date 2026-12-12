# Rooko

Rooko is an Android app that counts recognized Instagram Reels and YouTube Shorts, shows local progress through the Rook mascot, and offers paid Focus tools (Creator, Hashtag and YouTube shelves, Sleep routine, Daily count limit) through Rooko Pro.

**Release status:** Version 1 is complete. Version 1.0.1 (build 2) is the final v1 release on Google Play, tagged `v1.0.1`. All new work ships as version 2. See [docs/release/README.md](docs/release/README.md).

Product scope and requirements live in [PRD.md](docs/PRD.md) and [SRS.md](docs/SRS.md). Android is the product release target. Flutter web exists only for design-token previews and tooling.

## Setup

Requires Flutter 3.47 or later and Dart 3.13 or later.

```powershell
flutter pub get
flutter run -d <android-device>
```

Release builds read the RevenueCat key from `dart_defines.json` (copy `dart_defines.example.json`; the real file is ignored):

```powershell
flutter build appbundle --release --dart-define-from-file=dart_defines.json
```

## Checks

```powershell
dart format lib test
flutter analyze
flutter test
```

Detector registry tooling has its own Node tests: see [tool/detector_registry/README.md](tool/detector_registry/README.md).

## Project map

- `lib/core/` — design system tokens, models, platform bridge, Rooko Pro billing, diagnostics.
- `lib/features/` — screens: `onboarding/`, `today/`, `progress/`, `settings/` (including Focus tools), `foundation/` (token preview).
- `test/` — Flutter unit and widget tests, mirroring `lib/`.
- `android/` — native Android host and Kotlin services. Package ID: `com.heykakaa.rooko`.
- `assets/` — Rook art and Rive files, fonts, supported-app icons, onboarding showcase media.
- `web/` — Flutter web preview and `global.css` token mirror.
- `tool/` — `detector_registry/` (signed registry), `counter_harness/` (device counter QA), `dev/` (debug install), `rook_art/` (Rook SVG/Rive generators).
- `playstore/` — Play listing text and graphics.
- `docs/` — PRD, SRS, `release/`, `history/`, `qa/` evidence, `design/`, `strategy/`, `marketing/`, `ops/`, `superpowers/` plans and specs.
- `analysis/` — reverse-engineering findings for the reference app; preserve this evidence.
- `.agents/skills/` — project agent workflows. `AGENTS.md`, `context.md` and `progress.md` guide agent work.
