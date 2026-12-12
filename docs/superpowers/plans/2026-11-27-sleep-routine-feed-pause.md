# Sleep Routine Feed Pause Implementation Plan

> **For agentic workers:** Implement this approved plan inline, task by task, preserving unrelated uncommitted work. No tests are to be added or run unless the user requests testing or verification.

**Goal:** Replace the debug-only Sleep Routine spike with a local weekly schedule that pauses only recognized Instagram Reels and YouTube Shorts feeds.

**Architecture:** Flutter owns the in-app editor, disclosure, time pickers, and status. A versioned Flutter–Kotlin bridge reads and writes a dedicated local Sleep Routine store. The existing Android AccessibilityService observes only bounded feed-marker resource IDs for Sleep Routine, separately from counter and observed-time paths, and shows a service-owned overlay only when consent, service, exact profile, selected target, recognized feed, and active schedule all agree. Reuse the existing weekly schedule/DST model and replace break expiry with canceled occurrence start dates.

**Tech Stack:** Flutter/Dart, typed `MethodChannel`, Kotlin Android AccessibilityService, SharedPreferences, `WindowManager` accessibility overlay, existing detector profiles, and the approved transparent Rook image.

**Spec:** `docs/superpowers/specs/2026-11-27-sleep-routine-revised-design.md`

## Global Constraints

- Pause only recognized Instagram Reels and YouTube Shorts feeds; other screens remain usable.
- Schedule start/end times, weekdays, and targets are editable inside Rooko and stored locally.
- Cancellation skips only the current occurrence, keyed by the schedule's start date; future weekly occurrences remain unchanged.
- No temporary break action or bypass.
- Keep Sleep Routine consent separate from tracking/count consent.
- Sleep-only observation must not write counts, observed-feed time, analytics parameters, crash identifiers, or feed content.
- Fail closed on unsupported app versions, missing markers, permission loss, service disconnect, or overlay failure.
- Use the user-approved exact Rook asset at its mockup render scale; preserve the 70–80% pause surface and bottom actions.
- Do not add permissions, network requests, paywalls, or app-wide blocking.

## File Map

- `SleepRoutineSchedule.kt`, `SleepRoutineScheduleEvaluator.kt`: validated weekly schedule, local-time/DST window resolution, active occurrence lookup, and per-occurrence cancellation decision.
- `SleepRoutineStore.kt` (new): separate local preferences for schedule, purpose consent, and canceled start dates.
- `SleepRoutinePauseOverlay.kt`: 70–80% pause surface, exact Rook artwork, countdown, Return to Rooko, and Cancel tonight.
- `SelectedAppAccessibilityService.kt`: independent feed-marker observation, schedule-boundary refresh, fail-closed lifecycle, and removal of debug spike behavior.
- `MainActivity.kt`: typed `sleep_routine_v1` bridge, status snapshot, schedule/consent updates, cancel action, and Accessibility Settings handoff.
- `lib/core/platform/sleep_routine_platform.dart` (new): typed schedule/snapshot models and platform methods.
- `lib/features/settings/sleep_routine_screen.dart` (new), `focus_tools_screen.dart`: routine editor sheet, in-app disclosure, schedule preview, operational states, and Focus tools entry.
- `android/app/src/main/res/drawable-nodpi/rooko_sleep_routine.png` (new): transparent exact Rook used by the native overlay.
- `android/app/src/main/res/drawable-nodpi/rooko_sleep_routine_bubble.png` (new): aligned transparent snoring-bubble layer for the reduced-motion-aware native pulse.
- `docs/PRD.md`, `docs/SRS.md`, `docs/privacy-policy-google-sites.html`, `context.md`, `progress.md`, and this spec: active scope and accurate behavior/privacy records.

## Review Focus

- A target is not selected for count tracking: Sleep Routine still recognizes its supported feed without entering count or observed-time writes.
- Instagram or YouTube is open outside Reels/Shorts: do not show the pause overlay.
- An overnight occurrence is canceled after midnight: persist the prior day's start date and do not cancel next week's occurrence.
- A schedule boundary occurs without a new app event: the surface updates at the start/end boundary.
- Accessibility or overlay attachment becomes unavailable: remove or avoid the surface and report the routine inactive.

## Tasks

### Task 1: Promote the approved behavior into product and privacy documents

**Files:**
- Modify: `docs/superpowers/specs/2026-11-27-sleep-routine-revised-design.md`
- Modify: `docs/PRD.md` section 4.4 and user flow/build order
- Modify: `docs/SRS.md` with a Sleep Routine functional requirement
- Modify: `docs/privacy-policy-google-sites.html`
- Modify: root `context.md` and `progress.md`

- [x] Mark the revised spec approved for implementation and close the quote interaction as static encouragement.
- [x] Replace the stale whole-app/temporary-break Sleep Routine description with the feed-only, cancellable-occurrence flow.
- [x] Add acceptance requirements for local consent and schedule storage, recognized-feed-only gating, no count/time writes, and fail-closed service behavior.
- [x] Disclose the transient feed-marker observation and local schedule/cancellation data accurately in the local policy source.
- [x] Record active implementation status and the previous spike's limited evidence without representing it as feed-specific validation.

### Task 2: Implement schedule persistence and occurrence evaluation

**Files:**
- Modify: `SleepRoutineSchedule.kt`
- Modify: `SleepRoutineScheduleEvaluator.kt`
- Create: `SleepRoutineStore.kt`

- [x] Remove temporary-break state from the schedule model and evaluator.
- [x] Persist enabled state, supported targets, weekdays, wall-clock start/end minutes, separate purpose consent, and canceled occurrence start dates in a dedicated private preference file.
- [x] Add validation and safe defaults for malformed stored state; never restore an invalid enabled schedule.
- [x] Resolve same-day and overnight windows with the existing DST rules and expose the active window's start date and end instant.
- [x] Treat a canceled start date as inactive only for that matching occurrence; prune exceptions after their occurrence ends.

### Task 3: Add the typed bridge and Focus Tools editor

**Files:**
- Create: `lib/core/platform/sleep_routine_platform.dart`
- Create: `lib/features/settings/sleep_routine_screen.dart`
- Modify: `MainActivity.kt`
- Modify: `focus_tools_screen.dart`

- [x] Implement a typed, versioned bridge for snapshot, save schedule, set purpose consent, enable/disable, cancel active occurrence, and open Accessibility Settings.
- [x] Add Sleep Routine as a near-full-height Focus Tools sheet using existing header, spacing, typography, and theme tokens.
- [x] Provide target and weekday selection, in-app start/end time pickers, equal-time validation, enabled state, and next-occurrence preview.
- [x] Show the separate disclosure before first enable; if accepted and Accessibility is off, open system settings and refresh actual permission/service state on resume.
- [x] Explain missing app/profile, permission, service, and overlay states without implying an inactive routine is enforcing a pause.

### Task 4: Replace the debug overlay with the approved pause surface

**Files:**
- Modify: `SleepRoutinePauseOverlay.kt`
- Add: `android/app/src/main/res/drawable-nodpi/rooko_sleep_routine.png`
- Modify: `MainActivity.kt` and `focus_tools_screen.dart` to remove the debug spike controls/channel

- [x] Render the 70–80% height dark surface with the supplied transparent Rook at the same render scale as the approved mockup; animate only the separate bubble layer and use a static fallback when Android animations are disabled.
- [x] Show a live countdown to the active occurrence end, static motivational copy, Return to Rooko, and Cancel tonight.
- [x] Keep touch interaction from reaching the underlying short-form feed while the pause surface is visible.
- [x] On cancel, save only the active occurrence start date, hide the surface, and refresh the schedule decision.
- [x] Remove spike-specific consent keys, debug-only service suppression, temporary-break controls, and spike logging.

### Task 5: Integrate feed-only observation and service lifecycle

**Files:**
- Modify: `SelectedAppAccessibilityService.kt`
- Modify: `SleepRoutineScheduleEvaluator.kt` and `SleepRoutineStore.kt` if needed for boundary callbacks

- [x] Observe selected target packages using exact installed-version detector profiles, independent of whether those apps are selected for count tracking.
- [x] Inspect bounded resource IDs only for Sleep Routine; do not collect text, call count/dwell handlers, start observed-feed time, or create coverage/count records for a Sleep-only target.
- [x] Re-evaluate on feed entry/exit, schedule edits, Accessibility service connection, app resume where appropriate, wall-clock/date/timezone changes, and exact schedule boundaries.
- [x] Show the pause only when consent, enabled schedule, target, exact profile, recognized feed, operational service, and overlay attachment all succeed.
- [x] Remove the surface on feed exit, end boundary, cancellation, target change, Rooko foregrounding, service disconnect, interruption, or failed overlay attachment.
- [x] Preserve normal counting behavior for selected apps and keep Sleep-only consent independent from tracking consent.

### Task 6: Update progress and review the delivered diff

**Files:**
- Modify: `progress.md`, `context.md`, and this plan's task checkboxes

- [x] Record implementation scope, exact files, limitations, and any build/analyzer results actually gathered.
- [x] Review the feature diff for unrelated changes, content logging, count/time writes from Sleep-only observation, break remnants, and PRD/SRS consistency.
- [x] Do not claim OPPO, TalkBack, light/dark/AMOLED, large-text, or reduced-motion runtime validation unless it is actually performed.

## Completion Notes

- This plan does not authorize installing an APK or changing device Accessibility settings; implementation should remain usable for later device verification.
- Automated tests are intentionally outside this turn unless the user requests testing or verification.
- Ruling: The service-owned Android overlay uses a `ValueAnimator` with the approved aligned bubble layer rather than loading the Rive runtime inside `WindowManager`. The bubble image already contains the authored 120% scale, so the animator fades it without adding a second scale; the pulse may need retuning if its Rive source changes.
- Review fixes completed: Sleep-only window-state package metadata is used to dismiss the surface after leaving a target app, while only selected supported target apps have their trees inspected; count and diagnostic components remain gated on tracking consent/targets; root traversal and trailing scans are bounded; wall-clock changes invalidate boundaries; overlay detach and action failures remain visible; editor previews use native schedule resolution when unchanged; enabled edits are saved atomically; and current cancellation dates survive unrelated schedule edits.
- Verification: targeted Flutter analysis passed, `git diff --check` passed, and `android/gradlew.bat --no-daemon --no-configuration-cache assembleDebug` succeeded with the installed Temurin JDK 17 scoped to the command. Automated tests and device validation were not run. No APK was installed.
