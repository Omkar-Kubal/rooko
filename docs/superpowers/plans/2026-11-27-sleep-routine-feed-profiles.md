# Sleep Routine Feed Profiles Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Separate Sleep Routine feed recognition from counter item detection while keeping exact-version profile resolution and fail-closed behavior.

**Architecture:** Add a signed registry schema 3 collection of exact-version Sleep Routine feed profiles with required/excluded resource IDs and independent validation evidence. Kotlin's Sleep Routine service and Settings snapshot resolve only these profiles; existing count profiles and estimate logic remain separate. No profile is marked supported without evidence.

**Tech Stack:** Kotlin, Android AccessibilityService, Flutter platform snapshot, Node.js registry publisher, JSON Schema, JUnit/Robolectric, Node test runner.

**Spec:** `docs/superpowers/specs/2026-11-27-sleep-routine-feed-profiles-design.md`

## Global Constraints

- Only selected Instagram Reels and YouTube Shorts feeds are in scope.
- Sleep Routine may inspect bounded visible resource IDs only; it must not read or retain feed text, images, audio, video, item IDs, counts, or observed time.
- No exact app version becomes supported without a signed, unexpired profile and passing independent feed-recognition validation.
- Existing schema 1 and 2 detector registries and count profiles remain compatible.
- Existing Sleep Routine consent remains separate from counting consent and must be accepted by the user before live observation.

## Review Focus

- The old count profile or estimate-only marker path must not activate Sleep Routine: verify the feed profile resolver is independent.
- An app update must fail closed: verify package and version must both match exactly.
- Non-feed UI must remain usable: verify excluded markers and missing required markers hide the pause surface.
- Invalid signed evidence must not promote a profile: verify schema parser and publisher reject missing or failing validation.
- Resource IDs must be compared in the same package-qualified format: verify service collection and profile matching end to end.

---

### Task 1: Add independent Sleep Routine profile model

**Files:**
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/SleepRoutineFeedProfile.kt`
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/SleepRoutineFeedProfileTest.kt`
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/DetectorVersionRegistry.kt`
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/DetectorVersionRegistryTest.kt`

**Interfaces:**
- `SleepRoutineFeedValidation.passesGate()` enforces the spec thresholds.
- `SleepRoutineFeedProfile.isRecognizedFeed(visibleResourceIds)` requires all required IDs and no excluded IDs.
- `SleepRoutineFeedProfiles.forVersion(packageName, versionName, registry)` returns only an exact, validated profile.
- `VerifiedDetectorRegistry.sleepRoutineProfileFor(packageName, versionName)` resolves exact feed profiles separately from count profiles.

- [x] Write Kotlin tests for exact version matching, missing/extra markers, excluded markers, package mismatches, profile gate failures, and schema 1/2 behavior.
- [x] Run the focused Android test class and confirm new profile tests fail for missing types/behavior.
- [x] Implement bounded profile/value types and the exact-version resolver.
- [x] Run the focused Android tests; verify legacy count-profile tests remain unchanged.

### Task 2: Extend signed registry and publisher to schema 3

**Files:**
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/DetectorVersionRegistry.kt`
- Modify: `tool/detector_registry/registry.mjs`
- Modify: `tool/detector_registry/registry.schema.json`
- Test: `tool/detector_registry/registry.test.mjs`
- Test: Android signed registry tests and fixtures

**Interfaces:**
- Schema 3 contains existing `entries` and count `profiles`, plus `sleepRoutineProfiles`.
- Every sleep profile includes exact package/version, required and excluded package-qualified IDs, and passing feed-specific validation.
- Existing app-version `status: catalogued` remains compatible with an independent Sleep Routine profile; `status: disabled` blocks resolution.

- [x] Add Node tests for schema 3 acceptance, payload building/signing, exact version binding, resource ID bounds, duplicates/overlap, invalid metrics, and schema 1/2 compatibility.
- [x] Add Android tests for signed schema 3 parsing and Sleep Routine profile resolution; include a crossed package/version negative case.
- [x] Implement matching Kotlin and Node validators plus JSON Schema definitions.
- [x] Run the focused Node registry tests and Android registry tests.

### Task 3: Wire profile lookup into Sleep Routine

**Files:**
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/MainActivity.kt`
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/SelectedAppAccessibilityService.kt`
- Test: profile resolver and existing Sleep Routine activation/service tests

**Interfaces:**
- Settings `profileSupported` is computed with `SleepRoutineFeedProfiles`, not `DetectorProfiles`.
- Service observation resolves the installed exact Sleep Routine profile and matches package-qualified resource IDs.

- [x] Add an integration test proving catalog-only count entries can still resolve a separately validated Sleep Routine profile.
- [x] Add a test proving the count estimator/profile path cannot grant Sleep Routine support.
- [x] Wire the new resolver into snapshot and live feed observation; keep the no-profile path hiding the overlay.
- [x] Run targeted Android tests and inspect the service diff for content/count/time writes.

### Task 4: Document support and validation boundary

**Files:**
- Modify: `docs/SRS.md` FR-077
- Modify: `docs/PRD.md` Sleep Routine flow
- Modify: `context.md`
- Modify: `progress.md`
- Modify: registry publisher documentation/catalog schema as needed

- [x] State that Sleep Routine profiles are independent of count profiles and must pass the feed-specific validation gate.
- [x] Record existing estimate markers only as candidate references; do not add them as supported profiles.
- [x] Record that OPPO Instagram 457.0.0.55.73 and YouTube 21.47.483 remain unsupported until live validation and signed publication.

### Task 5: Verify implementation

- [x] Run focused Node registry tests.
- [x] Run focused Android registry, profile, and Sleep Routine tests.
- [x] Run Flutter analyzer for the Sleep Routine snapshot/editor surface.
- [x] Assemble the Android debug APK.
- [x] Preserve device evidence boundaries: without accepted Sleep Routine consent and validated profiles, do not attempt feed observation or claim overlay validation.

### Task 6: Close post-implementation review findings

- [x] Resolve Sleep-only event subscriptions from Sleep Routine profiles and add a regression proving a catalogued Sleep target receives events with counting unsupported.
- [x] Make the bounded scanner return an explicit completeness result; node/fetch caps and missing child handles fail closed, including when an excluded marker is beyond the scan budget.
- [x] Align Sleep Routine required/excluded resource-name validation to the scanner's 80-character limit in the publisher, schema, Android parser, and tests; preserve counter-profile limits.
- [x] Require actual JSON strings for Sleep profile IDs, version names, and validation report IDs; reject number, boolean, and null coercion.
- [x] Correct publisher documentation to state that schema 3 requires the `sleepRoutineProfiles` array, which may be empty.
- [x] Update PRD FR-077, SRS FR-077, project context, and progress with the complete-scan safety rule and the evidence boundary.
- [x] Run all registry Node tests (35/35), relevant Android Sleep Routine and registry tests (43/43), `git diff --check`, schema JSON parsing, and `:app:assembleDebug`.

**Remaining release gates:** OPPO Instagram `457.0.0.55.73` and YouTube `21.47.483` remain unsupported; no production Sleep Routine profile exists. Separate Sleep Routine consent has not been accepted. Do not claim live feed detection or pause-screen behavior until exact-version, multi-device validation and consented device checks are complete. The full Android unit suite run completed 197 tests with one `ProgressMigrationTest` database-open failure; an isolated rerun reproduced it. That test is outside the changed code and remains an open repository verification issue.
