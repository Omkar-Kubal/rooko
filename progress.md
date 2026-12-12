# Rooko project progress

## Version status

- **Version 1: complete (2026-12-12).** Final v1 build `1.0.1+2`, tagged `v1.0.1`. Release summary: [docs/release/README.md](docs/release/README.md). The full v1 work log, including QA evidence links, moved to [docs/history/v1-progress.md](docs/history/v1-progress.md).
- **Version 2: in development** on branch `release/rooko-2.0.0`, version `2.0.0+3` (2026-12-12). All new work ships as version 2. Add v2 entries below, newest first.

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
