# Sleep Routine Implementation Plan

> **Superseded on 2026-11-27.** The user revised the feature to pause only recognized Instagram Reels and YouTube Shorts, with in-app editable times, a dedicated Rook pause screen, a countdown, no breaks, and cancellation of only the current scheduled occurrence. Do not execute this older whole-app/15-minute-break plan. Use the revised design draft at [2026-11-27-sleep-routine-revised-design.md](../specs/2026-11-27-sleep-routine-revised-design.md) as the current behavior source.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let users configure one local weekly schedule that pauses Instagram, YouTube, or both during selected days and times, with a temporary break.

**Architecture:** Flutter owns the Focus tools editor and status. Kotlin owns the schedule, permission-purpose state, foreground-package evaluation, local persistence, and a touchable pause surface attached to the existing AccessibilityService. The current counting rules remain separate from the sleep schedule.

**Tech Stack:** Flutter/Dart, typed Flutter–Kotlin platform channel, Android `AccessibilityService`, `WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY`, private `SharedPreferences`, Kotlin unit tests, Flutter widget tests.

**Spec:** [PRD §4.4](../../PRD.md#44-creator-shelf-and-candidate-focus-tools) (exploratory candidate); [SRS §3.4](../../SRS.md#34-deferred-limits-and-interruption) (interruptions remain deferred and are not active acceptance criteria).

**Status:** User approved implementation and, on 2026-11-27, waived the second-device, TalkBack, and service-disconnect runtime gates. Continue Tasks 2–6 with OPPO-only evidence. Do not claim waived checks passed or mark the feature release-ready.

## Global Constraints

- Keep Rooko Android-first and free; add no billing, paywall, advertising, or feature entitlement.
- Limit monitoring to the installed Instagram and YouTube packages. Do not expand broad package visibility.
- Keep tracking consent, sleep-routine disclosure/consent, count-app selection, and sleep-target selection as distinct states.
- Do not set `isAccessibilityTool=true`, issue synthetic taps, or read or persist target-app text, media, messages, or images for this feature. Persist only schedule configuration and a temporary-break expiry, locally.
- Do not add analytics, tracking records, Crashlytics content, notifications, exact alarms, foreground services, or `SYSTEM_ALERT_WINDOW` permission for the routine.
- Never claim an unbreakable phone-level lock. System navigation and access revocation remain available; when service access is lost, report the routine as unavailable.
- Keep FR-040–047 deferred. If approved, add a distinct sleep-routine SRS requirement rather than reusing counter-cap or override requirements.
- Use existing Flutter design tokens and the current Focus tools modal-sheet pattern. Pause-surface copy and controls must be accessible, monochrome, and usable with large text and TalkBack.

## Review Focus

1. A weekday that starts an overnight interval also owns its after-midnight portion; pin this in `SleepRoutineScheduleTest`.
2. A service restart, permission revocation, or OEM service stop must not be reported as active enforcement; pin status and recovery in `SleepRoutineTransitionPolicyTest` and device checks.
3. Sleep monitoring must work independently of count-app selection without recording counts when tracking consent is off; pin this in `SleepRoutineActivationPolicyTest`.
4. A temporary break must not be re-interrupted before its expiry and must reapply when it expires while a selected app remains foreground; pin this in `SleepRoutineScheduleTest` and `SleepRoutineTransitionPolicyTest`.
5. A full-screen accessibility overlay and the user-tapped Return to Rooko action must work on supported Android versions without the floating-counter overlay grant; validate in the initial device spike before completing the feature.

## Source and Scope

- **User-proposed concept:** a sleep mode for Instagram and YouTube during a user-chosen time range.
- **Rooko product proposal:** PRD §4.4 describes choosing Instagram, YouTube, or both; weekdays; start/end times; previewing the next interval; and offering a scheduled end, Return to Rooko, and a temporary break. This remains exploratory.
- **Current SRS state:** SRS §3.4 defers interruption behavior. It does not contain an active sleep-routine requirement. The user approved implementation on 2026-11-26; product scope remains exploratory until Task 6 updates PRD/SRS.
- **REA observation:** SocialLite static analysis found a sleep-window calculator and blocker path, but no live sleep interval was exercised. Treat this only as reference evidence, not proof of reliability or a Rooko requirement; see [SocialLite findings](../../../analysis/sociallite/FINDINGS.md).

### Goals

- Configure one recurring weekly pause window for installed Instagram, YouTube, or both.
- Show a clear pause surface when a chosen app enters the foreground during the active window, including when the window begins while the app is already open.
- Let the user return to Rooko or take a temporary break, then resume the schedule automatically when the break expires.
- Explain whether the routine is enabled, needs Accessibility access, or is unavailable because the service is not operating.

### Non-goals

- Reels/Shorts-only detection, time/count limits, usage reports, app uninstall/restriction APIs, remote control, notifications, or enforcement while Accessibility access is off.
- Multiple routines, per-app schedules, custom break durations, paid scheduling, or changes to Rook's count/progress state.

## Proposed User Flow

1. Settings → Focus tools → Sleep routine opens a near-full-height bottom sheet with the current schedule or a setup prompt.
2. Choose Instagram, YouTube, or both; select weekdays; set start and end times; review a preview showing the next active interval and the apps it covers.
3. Before first activation, read a separate in-app explanation of package-level monitoring and scheduled pauses, then affirmatively consent. Decline leaves the routine saved but off. If Android Accessibility access is missing, open Android Settings only after the disclosure and verify the actual service state on return.
4. Save and enable. The sheet shows Active only while the routine is enabled and the AccessibilityService is connected. If access is declined, revoked, or unavailable, keep the saved schedule and show a clear inactive reason with a recovery action.
5. During an active window, a selected app displays a Rooko pause surface with the local scheduled end time, Return to Rooko, and Temporary break. At the interval end or break expiry, reevaluate the current foreground package and remove or show the surface accordingly.

## Schedule Semantics Proposed for Review

- One shared weekly routine; the weekday applies to the day the interval starts. An interval from Monday 22:00 to Tuesday 06:00 belongs to Monday.
- Store local wall-clock minutes and evaluate with the current device timezone. Recompute after date/time/timezone changes and on service reconnect; use a monotonic timer only for the next transition while a selected target app is foreground.
- Treat equal start and end times as invalid instead of silently interpreting them as a 24-hour pause.
- **Proposed temporary break:** 15 minutes, shared across the apps selected for this routine, with no daily quota. It suspends only this routine and does not erase or change its schedule. This duration and shared scope need user approval before implementation.
- A user can leave via Android system navigation at any time. If the selected app remains foreground and the active window continues, reevaluate and show the pause surface again. The feature is a reversible pause, not a hard lock.
- Define exact DST behavior during implementation review: local-time interval preview must remain truthful across skipped/repeated clock times. Prefer an explicit, tested `java.time` resolution rule over fixed 24-hour arithmetic.

## Approaches Considered

1. **Recommended: AccessibilityService-owned overlay.** The existing service already receives package/window events for supported apps. A touchable `TYPE_ACCESSIBILITY_OVERLAY` can show the pause surface without requesting the separate floating-counter overlay permission. Evaluate only exact supported package IDs and the locally saved schedule. First prove the surface and user-tapped Return to Rooko path on-device.
2. **Application overlay permission.** Reuse an app overlay similar to the floating counter. This adds a separate special-access dependency and a second permission-recovery path, so it does not fit a routine that should have no floating-counter dependency.
3. **Start an Activity or use a scheduled notification/alarm at the boundary.** Android restricts background Activity starts, and this adds notification/exact-alarm behaviors that the PRD does not call for. Do not use this as the enforcement path.

Android documents `TYPE_ACCESSIBILITY_OVERLAY` as a window type available to a connected AccessibilityService and restricts background Activity launches. These platform facts support the recommendation but do not prove device/OEM behavior. Google Play's AccessibilityService policy requires a separate prominent disclosure, affirmative consent, and an accurate declaration for non-accessibility apps; its Device and Network Abuse policy prohibits unauthorized interference with other apps. The feature must receive a behavior-specific review before release; this plan does not establish Play approval.

## Proposed Architecture

- **Schedule model:** new Kotlin `SleepRoutineSchedule(enabled: Boolean, targetAppIds: Set<String>, weekdays: Set<DayOfWeek>, startMinuteOfDay: Int, endMinuteOfDay: Int, breakUntilEpochMillis: Long?, schemaVersion: Int)`. Validate IDs against `SupportedAppsNative`; store no arbitrary package names.
- **Evaluator:** pure Kotlin `SleepRoutineScheduleEvaluator.evaluate(schedule: SleepRoutineSchedule, now: ZonedDateTime, appId: String): SleepRoutineDecision` returns inactive, outside-window, on-break, active-until, or invalid/unavailable results. Keep interval evaluation separate from count detection.
- **Persistence:** new `SleepRoutineStore` stores the current schedule and separate sleep-purpose consent in app-private preferences. Corrupt or unsupported data fails closed to disabled. No history of when an app was opened or paused is stored.
- **Monitoring:** extend the service's monitored package set to the union of count-selected apps and enabled, separately consented sleep targets. Evaluate the sleep rule before the existing count-selection branch; the count detector still runs only under its current consent, selection, and profile gates. Ignore Rooko-owned overlay events to prevent loops or counts.
- **Boundary handling:** check on exact package window transitions, service connection, schedule updates, screen resume, and time/timezone changes. While a selected app remains foreground, schedule a single handler callback for the next routine/break transition; cancel it when leaving that package. Do not poll continuously or add an exact alarm.
- **Pause surface:** new native `SleepRoutinePauseOverlay` attached with `TYPE_ACCESSIBILITY_OVERLAY`, accessible labels/focus order, explicit app and scheduled-end text, Return to Rooko and Temporary break actions, and a safe remove/cleanup path on end, break, package exit, service disconnect, or disable.
- **Flutter bridge:** new typed `SleepRoutinePlatform` and `MethodChannelSleepRoutinePlatform` on `com.heykakaa.rooko/sleep_routine_v1`. Define `Future<SleepRoutineSnapshot> getSnapshot()`, `Future<void> saveSchedule(SleepRoutineSchedule schedule)`, `Future<void> setEnabled(bool enabled)`, `Future<void> setDisclosureConsent(bool accepted)`, `Future<void> takeTemporaryBreak()`, and `Future<bool> openAccessibilitySettings()`. `SleepRoutineSnapshot` carries the schedule, accessibility-enabled/service-operational flags, per-target installed status, and routine status; it carries no counts or feed content.
- **Flutter UI:** add a Sleep routine row to `FocusToolsScreen`; open `SleepRoutineScreen` through `_showFocusToolSheet`. Use AppIcons, AppColors, AppTypography, and existing sheet layout. Support preview, save/enable, disable, access-recovery status, and dirty-form Back behavior.

## Acceptance Map

| Source | Proposed acceptance | Evidence required before calling it complete |
|---|---|---|
| PRD §4.4; no active SRS ID yet | App choice, weekday, start/end, next-window preview, save/enable, end-time display, Return to Rooko, temporary break | Flutter widget tests plus production route and local persistence tests |
| SRS §3.1–3.4 consent/privacy | Separate affirmative sleep-purpose disclosure; decline, revoke, and unavailable states; no content retention or count coupling | Consent-state tests, Android service tests, privacy/Analytics source review |
| Android schedule behavior | Overnight start-day semantics, DST/timezone changes, date changes, service restart, active-window boundary, break expiry | Pure Kotlin scheduler tests and OPPO CPH2565 / Android 15 plus a second OEM/API target |
| Overlay and navigation | Pause surface appears only over exact selected supported packages; TalkBack can reach both actions; user can leave safely; no extra overlay permission | On-device spike and device walkthrough with Accessibility on/off and floating-counter overlay grant on/off |
| Rooko UI quality | Bottom sheet works in Light, Dark, AMOLED, reduced motion, TalkBack, and 200% text | Widget tests, analyzer, Android build, and device review |

No acceptance result is claimed by this planning document.

## Implementation Tasks

### Task 1: Prove the Android pause surface and settle open behavior

**Files:**
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/SleepRoutinePauseOverlay.kt` (throwaway spike, retained only after approval)
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/SelectedAppAccessibilityService.kt`
- Evidence: `docs/qa/2026-11-26-sleep-routine-overlay-spike.md`

- [ ] Build a minimal service-owned `TYPE_ACCESSIBILITY_OVERLAY` with the two proposed actions; do not add `SYSTEM_ALERT_WINDOW`, notifications, or background `startActivity` on automatic trigger.
- [ ] Verify it appears on exact Instagram/YouTube foreground events, does not appear on other packages, and can be removed on service disconnect.
- [ ] Verify the user-tapped Return to Rooko action and system Back/Home behavior on OPPO CPH2565 / Android 15 and one second Android device/API. Record the exact handoff and whether Android permits it.
- [ ] If the return action or accessible overlay is unreliable, stop before the full feature and revise the UX/approach with the user.

### Task 2: Implement and test the local weekly schedule model

**Files:**
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/SleepRoutineSchedule.kt`
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/SleepRoutineScheduleEvaluator.kt`
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/SleepRoutineScheduleTest.kt`

- [ ] Add failing tests for selected/unselected weekdays, same-day intervals, overnight start-day ownership, equal-time rejection, exact start/end boundaries, active break, expired break, date rollover, and the chosen DST/timezone rule.
- [ ] Run `cd android; .\gradlew.bat :app:testDebugUnitTest --no-configuration-cache` and confirm the schedule tests fail for the missing model/evaluator.
- [ ] Implement validated `SleepRoutineSchedule` and pure evaluator with explicit `ZonedDateTime` input and an immutable decision result.
- [ ] Rerun the unit tests and confirm exact boundary behavior, including no 24-hour interpretation for equal times.

### Task 3: Add private persistence, typed bridge, and separate purpose consent

**Files:**
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/SleepRoutineStore.kt`
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/MainActivity.kt`
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/SelectedAppAccessibilityService.kt`
- Create: `lib/core/platform/sleep_routine_platform.dart`
- Create: `test/core/platform/sleep_routine_platform_test.dart`
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/SleepRoutineStoreTest.kt`
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/SleepRoutineActivationPolicyTest.kt`

- [ ] Add failing tests for default-disabled state, valid save/load, bad schema fallback, separate count and sleep consent, and consent decline without enabling the rule.
- [ ] Implement private storage and `sleep_routine_v1` methods `getSnapshot`, `saveSchedule`, `setEnabled`, `acknowledgeDisclosure`, `takeTemporaryBreak`, and `openAccessibilitySettings`.
- [ ] Keep sleep targets separate from count-selected apps. Service configuration may monitor their union only while the respective purpose is enabled and consented; count writes remain behind current count gates.
- [ ] Test that sleep-only consent and service access create no count, observed-time aggregate, analytics parameter, or persisted target-app content.

### Task 4: Add foreground evaluation and pause-surface lifecycle

**Files:**
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/SelectedAppAccessibilityService.kt`
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/SleepRoutinePauseOverlay.kt`
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/SleepRoutineTransitionPolicy.kt`
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/SleepRoutineTransitionPolicyTest.kt`

- [ ] Add failing tests for exact package filtering, ignored self-overlay events, schedule start while app is already foreground, schedule end removal, break suppression/expiry, disabled routine, service restart, and access loss.
- [ ] Evaluate after package window changes and schedule/service/time broadcasts. Schedule one next-boundary callback only while a target package is foreground; cancel on package exit or service shutdown.
- [ ] Show a touchable pause overlay with app name, scheduled end, Return to Rooko, and Temporary break; ensure overlay failure is reported as unavailable and never as active.
- [ ] Preserve user escape through Android navigation and verify the routine reapplies only when its configured state and active window still require it.
- [ ] Run `cd android; .\gradlew.bat :app:testDebugUnitTest --no-configuration-cache` and verify all new lifecycle tests pass.

### Task 5: Add the Focus tools editor and status states

**Files:**
- Create: `lib/features/settings/sleep_routine_screen.dart`
- Modify: `lib/features/settings/focus_tools_screen.dart`
- Modify: `lib/features/settings/settings_screen.dart`
- Test: `test/features/settings/sleep_routine_screen_test.dart`
- Test: `test/features/settings/focus_tools_screen_test.dart`

- [ ] Add a Focus tools row and route it through the existing shared bottom-sheet helper.
- [ ] Add form controls for installed Instagram/YouTube targets, weekday selection, start/end time, next-window preview, Save/Enable, Disable, and status recovery.
- [ ] Show the separate feature disclosure before opening Android Accessibility Settings the first time. Decline leaves the schedule off; verify actual access after Settings returns.
- [ ] Test empty state, saved state, app selection, overnight preview, equal-time validation, unsaved Back, Android Back, permission denied/revoked, service unavailable, and service return.
- [ ] Test the sheet in Light, Dark, AMOLED, reduced motion, TalkBack semantics, and 200% text; confirm controls scroll into view and retain 48 dp targets.
- [ ] Run `flutter test --no-pub test/core/platform/sleep_routine_platform_test.dart test/features/settings/sleep_routine_screen_test.dart test/features/settings/focus_tools_screen_test.dart` and `flutter analyze --no-pub`.

### Task 6: Promote requirements only after approval and complete QA

**Files:**
- Modify: `docs/PRD.md` §4.4
- Modify: `docs/SRS.md` §3.4 and add a new requirement after FR-076 (candidate ID: FR-077)
- Modify: `docs/privacy-policy-google-sites.html`
- Modify: `context.md`, `progress.md`
- Create: `docs/qa/2026-11-26-sleep-routine/README.md`

- [ ] After user approval of the product behavior, promote Sleep routine from exploratory to active and add FR-077. Keep FR-040–047 deferred and do not add feed-only limits.
- [ ] Recheck the current AccessibilityService declaration and policy before release; document the new purpose and update disclosure only after the final data-flow review.
- [ ] Run all Flutter tests, analyzer, Kotlin unit tests, `flutter build apk --debug --no-pub`, and `git diff --check`.
- [ ] On OPPO CPH2565 / Android 15 and a second Android device, test same-day and overnight schedules, start while target app is open, end while pause is visible, break expiry, reboot/service restart, permission decline/revocation, floating-counter overlay grant absent, and return navigation.
- [ ] Verify no routine state appears in Analytics/Crashlytics, counter totals, observed-feed time, or exports; verify local deletion removes the schedule and break expiry.
- [ ] Record results and unresolved device/OEM behavior in the QA README. Do not claim reliable enforcement on untested Android/OEM combinations.

## Decisions Recorded

1. The user approved the proposed shared 15-minute temporary break.
2. Sleep targets are independent of count-app selection and use separate affirmative purpose consent.
3. Resolve DST gaps to the first valid local time; ambiguous starts use the earlier offset and ambiguous ends use the later offset.
4. The user approved the AccessibilityService overlay path after OPPO demonstrated attach and Return to Rooko. On 2026-11-27, the user waived the second-device, TalkBack, and service-disconnect runtime checks so implementation may continue with the OPPO evidence. The waiver does not change the unverified status of those checks.

## Current Platform and Policy References

- Android defines [`TYPE_ACCESSIBILITY_OVERLAY`](https://developer.android.com/reference/android/view/WindowManager.LayoutParams#TYPE_ACCESSIBILITY_OVERLAY) for windows overlaid by a connected AccessibilityService.
- Android documents [background activity launch restrictions](https://developer.android.com/guide/components/activities/secure-bal); do not assume a service-triggered Activity launch will succeed.
- Google Play's current [AccessibilityService policy](https://support.google.com/googleplay/android-developer/answer/10964491?hl=en) requires prominent disclosure, affirmative consent, and an accurate declaration for non-accessibility-tool apps using this API.
- Google Play's [Device and Network Abuse policy](https://support.google.com/googleplay/android-developer/answer/16559646) prohibits unauthorized interference with other apps. A future release review must determine how the user-configured pause fits the full policy and declarations.
