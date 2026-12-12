# Rooko releases

## Version 1 — complete (2026-12-12)

Version 1 is closed. No further features land under 1.x; new work ships as version 2.

| Item | Value |
| --- | --- |
| Final v1 build | `1.0.1+2` (`pubspec.yaml`), git tag `v1.0.1` |
| Play history | `1 (1.0.0)` published 2026-12-08, 178 countries, 100% rollout. `2 (1.0.1)` (adaptive launcher icon, listing refresh) sent for review 2026-12-08. |
| Package | `com.heykakaa.rooko`, Android `minSdk 29` |
| Free scope | Onboarding, Today, Progress (Day/Week), Rook's eight states, floating counter, Help & Feedback |
| Pro scope | Creator shelf, Hashtag shelf, YouTube shelf, Sleep routine, Daily count limit; `rooko_pro` (`monthly`, `yearly`) and `rooko_pro_lifetime` through Play Billing and RevenueCat |
| Counting | Package-scoped estimated counter for selected Instagram and YouTube versions; no validated exact-version profiles yet |
| Launch plan | [v1-launch-plan.md](v1-launch-plan.md) |
| Full v1 work log | [../history/v1-progress.md](../history/v1-progress.md) |

Known open items carried into version 2:

- Play real-time developer notifications are not enabled (needs the owner's go-ahead).
- Counter accuracy is unvalidated beyond manual device tests; Progress keeps estimated days unverified.
- Deferred by the PRD: Daily count limit overrides and unlock challenges, optional sync.

## Version 2 — in development

| Item | Value |
| --- | --- |
| Branch | `release/rooko-2.0.0`, started 2026-12-12 from tag `v1.0.1` |
| Version | `2.0.0+3` in `pubspec.yaml` (Play versionCode 3) |

Before the v2 release build:

- Replace the 1.0.1 notes in `lib/features/settings/local_release_notes.dart` (set `version` to `2.0.0`) and in `playstore/whats-new.md`.
- Record v2 scope decisions in `docs/PRD.md` and `docs/SRS.md`, and status in the root `progress.md`.
