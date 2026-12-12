# Sleep Routine: Reels and Shorts Pause

**Status:** Approved for implementation on 2026-11-27. The user approved the blocker mockup and asked to build the feed-only Sleep Routine described here.

## Intent

Let a user choose a repeating night schedule and pause only Instagram Reels and YouTube Shorts during that schedule. The block surface gives the user a way back to Rooko and a way to cancel only the current scheduled occurrence. It has no timed break.

## User-directed requirements

- Start and end times must be chosen and changed inside Rooko.
- The pause applies only while a recognized Instagram Reels or YouTube Shorts feed is visible. Other parts of Instagram and YouTube remain usable.
- The pause surface occupies about 70–80% of the screen, shows a feature-specific Rook centered above a countdown to the scheduled end, and keeps its action area at the bottom.
- No temporary break is offered.
- Canceling removes only that occurrence. It leaves the recurring weekly schedule and its later occurrences unchanged.
- Use useful schedule and DST logic already present in the worktree rather than rebuilding it.

## Approach

Use the existing Rooko `AccessibilityService` and its service-owned overlay. Reuse the weekly schedule model and evaluator, then trigger the overlay from a separate feed-recognition decision using the exact supported app profile. This fits feed-only behavior and avoids adding an app-wide restriction.

An app-level foreground block cannot distinguish Reels from Instagram messages or Shorts from ordinary YouTube videos. A service-launched full-screen Activity is also a less reliable Android handoff. The user’s requested pause surface and reuse of the current service select the existing overlay route.

## Goals and boundaries

- One repeating weekly schedule with a shared start/end range for the selected weekdays, matching the current model. The user has not requested different hours for each weekday.
- Local-only settings: selected targets, selected weekdays, start/end minutes, and dates on which one occurrence was canceled.
- Sleep-purpose disclosure and affirmative consent remain separate from tracking/count consent. Sleep targets remain separate from count-app selection.
- Feed recognition must not create count events, observed-feed duration, analytics parameters, or saved feed content.
- Do not add `SYSTEM_ALERT_WINDOW`, usage reports, background notifications, payment, or a hard phone-level lock.
- Unsupported app versions or missing feed markers fail closed and explain why the routine is inactive.

## UI requirements

### Routine editor

- Add **Sleep routine** to Settings → Focus tools and open it through the existing near-full-height Focus tools bottom-sheet route.
- Let the user select Instagram, YouTube, or both, select weekdays, and set start/end times with in-app time pickers. The model stores minutes of local wall-clock time; `start == end` is invalid.
- Preview the next scheduled interval and make enabled, needs-consent, needs-Accessibility, and service-unavailable states clear.
- Before first activation, show the separate Sleep Routine disclosure. If the user declines, keep the schedule off. If Accessibility is unavailable, open Android Accessibility settings only after consent and verify actual service state when Rooko resumes.

### Pause surface

- Keep the action area at the bottom and size the visible surface to approximately 70–80% of usable screen height; confirm that “screen” means height during visual review.
- Center the new Rook artwork. Place a live countdown immediately below it, counting down to the end of the active occurrence.
- Keep **Return to Rooko** as the navigation action. Replace the 15-minute break action with **Cancel tonight**. That action immediately cancels the current occurrence for all targets in this shared schedule; it does not edit weekday or time settings.
- Show a short motivational line such as “You’ve got this” as non-interactive text. There is no tap-to-rotate quote action.
- Android system navigation remains available. If the user returns to a recognized feed during an uncanceled active occurrence, the pause is evaluated again.
- Visual proposal: [Sleep Routine blocker mockup](../../mockups/sleep-routine-blocker.png). It uses a 390 × 844 dark-theme canvas with the pause surface at about 79% of screen height, the exact user-provided Rook at its original 212 px render scale, an illustrative countdown, static motivation, and the two actions. Its white reference background is removed for transparent placement. The countdown value and visual styling remain reviewable mockup choices, not implemented behavior.

## Mascot requirements

- Create a distinct night-pause Rook pose for this surface. Keep it local to this feature; do not add a ninth global count/progress state or change Today’s existing Sleeping Rook.
- Preserve Rook’s existing shape, color, and visual language. Provide transparent art at the overlay’s central scale.
- The active `assets/rook/rook-sleeping.svg` is already used for Today’s unavailable-monitoring state. The unused `assets/rook/rook-unconscious-concept.svg` shows X-shaped eyes and is not wired into the app; review it only as a visual reference, not as the assumed final asset.
- Keep the new pose's eyes shut; animate only the snoring bubble. Use the SVG/PNG static frame for reduced motion, and never let mascot motion delay the countdown, cancel action, or navigation.

### Selected face direction

- Keep this variation face-only: no hands, arms, legs, or extra night props. Preserve Ready Rook's brain shape and use the user's latest [exact Sleep Routine Rook reference](../../../assets/rook/brand-studies/sleep-routine-rook-exact-reference.png): shut eyes, a small relaxed closed smile, and a compact pale-blue snoring bubble near the nose. This reference supersedes the earlier open-mouth, drooling, oversized-bubble direction.
- The Ready-based implementation is in `assets/rook/rook-sleep-routine.svg` and `assets/rook/rook-sleep-routine.riv`; its static source and bubble overlay are generated by `tool/generate_rook_sleep_routine_art.ps1`, and `tool/patch_rook_sleep_routine_rive.mjs` builds the separate Rive file. Keep the bubble compact and softly rounded, with a small taper toward the face. Rive fades a 120%-scale bubble overlay in and out to create a gentle inhale/exhale pulse. Keep the brain silhouette, closed eyes, and smile still. The SVG/PNG is the reduced-motion frame.
- The earlier [facial variation sheet](../../../assets/rook/brand-studies/sleep-routine-rook-facial-variations.png), [pose variation sheet](../../../assets/rook/brand-studies/sleep-routine-rook-variations.png), and [Goodnight Rook preview](../../../assets/rook/brand-studies/goodnight-rook-concept.png) are superseded.
- The generated white-background study remains a concept reference. The new transparent implementation uses Ready's embedded transparent PNG as its base and adds only the closed-eye expression, closed smile, and snoring bubble. The native overlay uses the exact static image plus the aligned bubble overlay and reproduces the authored 120%-scale fade with Android `ValueAnimator`; when Android animations are disabled, the static image remains. The `.riv` file remains the motion source of truth, but its runtime is not embedded in the Kotlin service overlay.

## Logic requirements

1. Keep exact supported package filtering and use the installed version’s validated feed markers. Reuse `AppDetectorProfile.isRecognizedFeed(viewIds)` for feed recognition where the exact profile supports it; do not require item identity or dwell just to know that a short-form feed is open.
2. Separate feed recognition from the count-writing and observed-time paths. Sleep-only consent can observe the minimum transient structure needed to identify the selected feed, but it cannot create count records or duration aggregates.
3. Evaluate the schedule on feed entry, service connection, schedule edits, and active-window boundaries. If the interval starts while the user is already on a recognized short-form feed, evaluate the current root then. Hide the surface when the user leaves that feed, the interval ends, the occurrence is canceled, or service access is lost.
4. Keep the current local-time, overnight start-day, and DST rules. Use the same resolved end instant for the countdown and the scheduled removal. Re-evaluate after date, clock, or timezone changes.
5. Replace temporary-break expiry with a canceled-occurrence date keyed to the schedule’s start date. A Monday overnight occurrence canceled after midnight still records Monday; the next Monday occurrence remains scheduled. Remove old exception dates after their occurrence has ended.
6. Show the pause only when both the schedule is active and the exact Reels/Shorts feed is recognized. Instagram home/profile/messages and YouTube home/search/watch pages must not be blocked.
7. On service disconnect, disabled/revoked access, unsupported profile, or overlay attachment failure, remove any attached surface and report the routine as unavailable; never report it active without an operating surface.

## Existing work and reuse

| Existing item | Current behavior | Reuse or change |
| --- | --- | --- |
| `SleepRoutineSchedule.kt` | Stores enabled state, Instagram/YouTube targets, weekdays, start/end minutes, break expiry, and schema version; validates IDs and times | Reuse validation and weekly shape; remove `breakUntilEpochMillis`; add canceled occurrence dates in private persistence |
| `SleepRoutineScheduleEvaluator.kt` | Handles same-day and overnight windows, weekday ownership, next-window preview, exact boundaries, and recorded DST resolution | Reuse window and DST logic; replace `OnBreak` with canceled-occurrence handling and require recognized-feed state before activation |
| `AppDetectorProfile.isRecognizedFeed(viewIds)` | Matches a supported profile’s feed-marker set | Reuse as a feed-only signal, isolated from the detector’s count/dwell writes |
| `SleepRoutinePauseOverlay.kt` | Debug spike overlay covers the full window; centers a text card; offers Return to Rooko and a 15-minute break | Reshape to the requested 70–80% surface, new Rook, countdown, Return to Rook, and cancel-current-occurrence action |
| `SelectedAppAccessibilityService.kt` spike branch | Shows the surface whenever Instagram or YouTube is foreground, regardless of which screen is open | Replace with exact feed recognition plus schedule evaluation; remove debug spike behavior after migration |
| `assets/rook/rook-sleeping.svg` | Today pose when tracking is unavailable | Keep separate; do not reuse as the feature-specific pause pose without a design decision |
| `assets/rook/rook-unconscious-concept.svg` | Unused X-eyed concept | Optional visual reference only; not currently wired or approved for this use |
| `SleepRoutineScheduleTest.kt` | Covers weekday, overnight, boundaries, temporary break, and DST behavior | Retain valid schedule/DST cases; replace break tests with canceled-occurrence tests |
| `SleepRoutineStoreTest.kt`, `SleepRoutineActivationPolicyTest.kt`, `sleep_routine_platform_test.dart` | Test scaffolds were added, but store, policy, and bridge production code does not exist yet; some expectations still refer to breaks | Rewrite tests to assert feed-only gating, separate consent, local cancellation exceptions, and no count/time writes before implementation |

## Acceptance checklist

### UI

- [ ] In-app start/end time selection, weekday/target editing, next-window preview, persistence, and equal-time validation.
- [ ] Correct sheet routing, Android Back behavior, permission recovery, denied/revoked/service-unavailable states.
- [ ] Pause surface measured at the agreed screen size, centered Rook, readable live countdown, bottom actions, and no break control.
- [ ] Review Light/Dark/AMOLED, reduced motion, TalkBack labels/focus order, and large text.

### Mascot

- [x] New feature-specific transparent Rook artwork, separate from Today’s Sleeping state; it follows the user reference with shut eyes, a closed smile, and a compact snoring bubble.
- [x] Bubble-only inhale/exhale pulse, with shut eyes and a static fallback when system animations are disabled.
- [ ] Visual fit at the overlay size on device, including reduced-motion behavior.

### Logic and privacy

- [ ] Schedule starts/ends at the correct local boundaries, including overnight and DST cases.
- [ ] Recognized Reels/Shorts trigger the pause; Instagram’s other screens and YouTube long-form screens do not.
- [ ] Start boundary works when a short-form feed is already open; leaving the feed hides the surface.
- [ ] Canceling one occurrence stays canceled for that same night and leaves all later weekly occurrences unchanged.
- [ ] No break state, count writes, observed-time writes, analytics parameters, crash identifiers, or saved target-app content.
- [ ] Permission decline/revocation, service disconnect, unsupported versions, and overlay attach failure fail closed.
- [ ] OPPO feed-specific device verification is required for this revised surface. The earlier OPPO spike verified only app-window triggering and its old controls; the second-device, TalkBack, and service-disconnect checks remain unverified under the user’s prior waiver.

## Implementation status

Implementation plan: [Sleep Routine feed pause](../plans/2026-11-27-sleep-routine-feed-pause.md). The earlier app-window spike and temporary-break action are superseded. Schedule, local consent, feed recognition, the pause surface, Flutter editor, and typed bridge are implemented. Schedule preferences are excluded from backup and device transfer; Sleep-only window changes use transient package metadata to dismiss the surface, while view-tree inspection remains limited to selected supported target apps. Count and diagnostic paths remain gated on tracking consent/targets. Targeted Flutter analysis reported no issues, and the Android debug APK compiled with `android/gradlew.bat --no-daemon --no-configuration-cache assembleDebug` under Temurin JDK 17. Automated tests and device checks were not run in this pass. Device feed transitions, exact-profile availability, Accessibility and overlay failure behavior, large text, themes, reduced motion, and the broader acceptance checks remain unverified; this is not release-ready.
