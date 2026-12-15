# Pause for Payments Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let the user switch Rooko's Accessibility service off for a payment (Quick Settings tile or Settings row), remind them with a notification, a tile state and a Today card, and clear all of it when they turn the service back on.

**Architecture:** A small Kotlin `PaymentPauseStore` holds the paused flag and start time. `SelectedAppAccessibilityService` gains `requestPaymentPause()` (write flag, tear down overlays, post notification, `disableSelf()`) and clears the flag in `onServiceConnected`. A new `PaymentPauseTileService` and a `PaymentPauseNotifier` share one `PaymentPauseDestination` intent builder. Flutter reads `paymentPaused` from the existing tracking snapshot and calls two new tracking-channel methods.

**Tech Stack:** Kotlin (Android `AccessibilityService`, `TileService`, `NotificationManager`), JUnit Kotlin unit tests, Flutter/Dart widget tests, existing `com.heykakaa.rooko/tracking` MethodChannel.

**Spec:** [PRD section 4.5](../../PRD.md#45-pause-for-payments-version-2), [SRS FR-081](../../SRS.md) (section 3.15), AGENTS.md "Pause for payments" rule.

## Global Constraints

- Free for every user; no Pro gate, not listed under Focus tools.
- minSdk 29. Destination: `Settings.ACTION_ACCESSIBILITY_SETTINGS` with `:settings:fragment_args_key` set to Rooko's service, so Settings highlights its row. (2026-12-14: `ACTION_ACCESSIBILITY_DETAILS_SETTINGS` is not in the public SDK and its activity requires a signature permission, so it was dropped.)
- API 34+: `TileService.startActivityAndCollapse(PendingIntent)`; below: the `Intent` overload.
- Persist only `payment_pause_active` (Boolean) and `payment_pause_started_at_millis` (Long) in the existing `rooko_tracking` preferences (already excluded from backup and transfer). Write the flag before `disableSelf()`.
- One notification channel `payment_pause`, name "Payment pause", `IMPORTANCE_LOW`; notification id `4101`; no foreground service, no alarm.
- Copy (exact): tile label "Pause for payment"; paused tile "Rooko paused" / subtitle "Tap to resume"; notification title "Rooko is paused", text "Turn it back on after your payment", action "Turn back on"; Settings row title "Pause for payment", subtitle "For payment and banking apps that block Accessibility"; permission reason "Rooko can remind you to turn tracking back on."; Today card title "Paused for payment", body "Rooko isn't counting. Turn it back on when you're done.", button "Turn back on".
- Never name Google Pay or a bank in app copy; never detect the foreground payment app; never pause automatically; no Analytics parameter or Crashlytics key.
- `POST_NOTIFICATIONS` is requested only from the Settings row path on API 33+; declining still pauses. The tile path never prompts.

## Review Focus

- Accessibility turned off from Android Settings (not via Rooko): the paused card and notification must not appear. Test in Task 1 (`externalDisableShowsNoPausedState`).
- Pause tapped twice quickly (tile double tap): one notification, one flag write, no crash when `instance` is already null. Test in Task 2 (`secondPauseWithoutServiceIsNoOp`).
- Process killed between flag write and `disableSelf()`: on next app open the service is still enabled, so the snapshot must report not paused once `onServiceConnected` runs. Test in Task 1 (`connectClearsStaleFlag`).
- Notifications blocked at the system level after being granted: pause still completes; notifier returns false. Test in Task 3 (`postReturnsFalseWhenNotificationsDisabled`).
- Large text (200%) on the Today card and Settings row: no overflow. Tests in Tasks 5 and 6.

---

### Task 1: PaymentPauseStore

**Files:**
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/PaymentPauseStore.kt`
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/PaymentPauseStoreTest.kt`

**Interfaces:**
- Produces: `internal class PaymentPauseStore(private val preferences: SharedPreferences)` (built from `context.getSharedPreferences(SelectedAppAccessibilityService.TRACKING_PREFERENCES, MODE_PRIVATE)`; tests use Robolectric 4.17, already on the test classpath) with `fun markPaused(nowMillis: Long)`, `fun clear()`, `val isPaused: Boolean`, `val startedAtMillis: Long?`; constants `PAYMENT_PAUSE_ACTIVE_KEY = "payment_pause_active"`, `PAYMENT_PAUSE_STARTED_AT_KEY = "payment_pause_started_at_millis"`.

- [ ] **Step 1: Write failing tests** `markPausedSetsFlagAndTime` (markPaused(1_000) → isPaused true, startedAtMillis 1_000), `connectClearsStaleFlag` (markPaused then clear → isPaused false, startedAtMillis null), `externalDisableShowsNoPausedState` (fresh store → isPaused false), `corruptValueReadsNotPaused` (active key stored as a String → isPaused false).
- [ ] **Step 2: Run** `cd android; ./gradlew :app:testDebugUnitTest --tests "com.heykakaa.rooko.PaymentPauseStoreTest"` — expect FAIL (class missing).
- [ ] **Step 3: Implement** `PaymentPauseStore`; read each key independently and treat a wrong type as absent. `markPaused` uses `edit().commit()` (synchronous), not `apply()`, because `disableSelf()` follows immediately.
- [ ] **Step 4: Run the same command** — expect PASS.
- [ ] **Step 5: Commit** `git commit -m "Add payment pause store"` with both files.

### Task 2: Service pause and resume

**Files:**
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/SelectedAppAccessibilityService.kt`
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/PaymentPauseController.kt`
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/PaymentPauseControllerTest.kt`

**Interfaces:**
- Consumes: `PaymentPauseStore` (Task 1); `PaymentPauseNotifier.post(): Boolean` and `cancel()` (Task 3; inject as an interface `PaymentPauseReminder` so this task tests with a fake).
- Produces: `internal class PaymentPauseController(store, reminder, clock: () -> Long, teardown: () -> Unit, disable: () -> Unit)` with `fun pause(): Boolean` and `fun onServiceConnected()`. Companion on the service: `fun requestPaymentPause(): Boolean` (returns false when `instance == null`) and `fun isPaymentPaused(context: Context): Boolean`.

- [ ] **Step 1: Write failing tests:**
  - `pauseOrder`: a recording fake shows the order store.markPaused, teardown, reminder.post, disable.
  - `pauseWritesFlagEvenIfReminderFails`: reminder.post returns false, and markPaused and disable still run.
  - `secondPauseWithoutServiceIsNoOp`: the companion returns false when no instance exists.
  - `connectClearsFlagAndCancelsReminder`.
- [ ] **Step 2: Run** `./gradlew :app:testDebugUnitTest --tests "com.heykakaa.rooko.PaymentPauseControllerTest"` — expect FAIL.
- [ ] **Step 3: Implement** the controller. Wire it in the service:
  - Build the controller in `onCreate`.
  - Call `controller.onServiceConnected()` at the start of `onServiceConnected`.
  - `teardown` hides `FloatingCounterOverlay` and `SleepRoutinePauseOverlay`.
  - `disable` calls `disableSelf()`.
- [ ] **Step 4: Run** the test and the full suite `./gradlew :app:testDebugUnitTest` — expect PASS.
- [ ] **Step 5: Commit** `git commit -m "Pause Accessibility service for payments"`.

### Task 3: Destination intent and reminder notification

**Files:**
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/PaymentPauseDestination.kt`, `PaymentPauseNotifier.kt`
- Modify: `android/app/src/main/AndroidManifest.xml` (add `<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />`)
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/PaymentPauseDestinationTest.kt`, `PaymentPauseNotifierTest.kt`

**Interfaces:**
- Produces: `object PaymentPauseDestination { fun intent(context: Context, sdkInt: Int = Build.VERSION.SDK_INT): Intent }`; `class PaymentPauseNotifier(context) : PaymentPauseReminder` with `post(): Boolean`, `cancel()`, and constants `CHANNEL_ID = "payment_pause"`, `NOTIFICATION_ID = 4101`.

- [ ] **Step 1: Write failing tests** (Robolectric, `@Config(sdk = [33])` and `[32]`):
  - `api33UsesDetailsSettingsWithComponent`: the action is `ACTION_ACCESSIBILITY_DETAILS_SETTINGS`, and `EXTRA_COMPONENT_NAME` flattens to `com.heykakaa.rooko/.SelectedAppAccessibilityService`.
  - `api32UsesAccessibilityList`.
  - `postReturnsFalseWhenNotificationsDisabled`.
  - `notificationCopyMatchesSpec`: the title, text and action label match Global Constraints exactly.
- [ ] **Step 2: Run** the two test classes — expect FAIL.
- [ ] **Step 3: Implement.**
  - The notifier creates the channel lazily.
  - It uses `setOnlyAlertOnce(true)` and `setAutoCancel(false)`.
  - Its content intent and its single action both use an immutable `PendingIntent` of `PaymentPauseDestination.intent`.
  - `post()` returns false when `NotificationManagerCompat.areNotificationsEnabled()` is false.
- [ ] **Step 4: Run** — expect PASS.
- [ ] **Step 5: Commit** `git commit -m "Add payment pause reminder notification"`.

### Task 4: Quick Settings tile

**Files:**
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/PaymentPauseTileService.kt`, `PaymentPauseTileState.kt`
- Modify: `AndroidManifest.xml`: a `<service android:name=".PaymentPauseTileService" android:exported="true" android:label="Pause for payment" android:icon="@drawable/ic_payment_pause_tile" android:permission="android.permission.BIND_QUICK_SETTINGS_TILE">` with an intent filter on `android.service.quicksettings.action.QS_TILE`. Add the monochrome 24 dp vector `ic_payment_pause_tile.xml` (a pause glyph).
- Test: `android/app/src/test/kotlin/com/heykakaa/rooko/PaymentPauseTileStateTest.kt`

**Interfaces:**
- Consumes: `SelectedAppAccessibilityService.requestPaymentPause()`, `isPaymentPaused(context)`, `isEnabled(context)`; `PaymentPauseDestination.intent`.
- Produces: `enum class PaymentPauseTileMode { READY, PAUSED, OFF }` and `fun tileMode(serviceConnected: Boolean, paused: Boolean): PaymentPauseTileMode`.

- [ ] **Step 1: Write failing test** `tileModes`:
  - (true, false) → READY.
  - (false, true) → PAUSED.
  - (false, false) → OFF.
  - (true, true) → READY, because a connected service wins and the stale flag is cleared on connect.
- [ ] **Step 2: Run** — expect FAIL.
- [ ] **Step 3: Implement.**
  - `onStartListening` sets the label, subtitle (API 29+) and state from `tileMode`:
    - READY is `STATE_ACTIVE` with "Pause for payment".
    - PAUSED is `STATE_INACTIVE` with "Rooko paused" / "Tap to resume".
    - OFF is `STATE_INACTIVE` with "Rooko off".
  - `onClick`:
    - READY calls `requestPaymentPause()`, then `qsTile.updateTile()`.
    - Otherwise it calls `startActivityAndCollapse`, with the `PendingIntent` overload on API 34+.
  - On `requestPaymentPause()` and on service connect, call `TileService.requestListeningState(context, ComponentName(context, PaymentPauseTileService::class.java))`.
- [ ] **Step 4: Run** unit tests and `flutter build apk --debug` — expect PASS and a successful build.
- [ ] **Step 5: Commit** `git commit -m "Add Pause for payment Quick Settings tile"`.

### Task 5: Bridge and Settings row

**Files:**
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/MainActivity.kt`
  - Add `"paymentPaused"` to `buildTrackingSnapshot`.
  - Add tracking methods `"pauseForPayment"`, `"requestNotificationPermission"` and `"openPaymentPauseSettings"`.
- Modify: `lib/core/platform/tracking_platform.dart` (`TrackingSnapshot.paymentPaused`, default false; three new `TrackingPlatform` methods), `lib/features/settings/settings_screen.dart`
- Test: `test/core/platform/tracking_platform_test.dart`, `test/features/settings/settings_screen_test.dart`

**Interfaces:**
- Produces (Dart):
  - `Future<bool> pauseForPayment()`.
  - `Future<bool> requestNotificationPermission()`: true when granted or below API 33.
  - `Future<bool> openPaymentPauseSettings()`.
  - `bool TrackingSnapshot.paymentPaused`.
- Kotlin:
  - `requestNotificationPermission` uses `ActivityCompat.requestPermissions` with request code `4102`.
  - It completes the pending `MethodChannel.Result` in `onRequestPermissionsResult`.
  - A second call while one is pending returns false.

- [ ] **Step 1: Write failing tests:**
  - `snapshotParsesPaymentPaused`.
  - `pauseForPaymentInvokesChannel`.
  - `settingsShowsPauseRowOnlyWhenServiceOperational`.
  - `pauseRowAsksPermissionReasonThenPauses`: the reason text is shown, Continue calls requestNotificationPermission, then pauseForPayment.
  - `pauseRowPausesWhenPermissionDeclined`.
  - `pauseRowHasNoProCrown`.
  - `pauseRowLargeTextNoOverflow` at a 2.0 text scale.
- [ ] **Step 2: Run** `flutter test test/core/platform/tracking_platform_test.dart test/features/settings/settings_screen_test.dart` — expect FAIL.
- [ ] **Step 3: Implement.**
  - Place the row in the Tracking section under "Apps, access".
  - Before the first in-app pause, show the reason in a sheet with Continue and Not now; both lead to the pause.
  - Remember that the reason was shown in `SharedPreferences` key `payment_pause_reason_shown`.
  - Use `AppTypography`, `AppIcons`, `AppSpacing`; add a pause glyph to `AppIcons` if none exists.
- [ ] **Step 4: Run** the same tests plus `flutter analyze` — expect PASS and no new issues.
- [ ] **Step 5: Commit** `git commit -m "Add Pause for payment to Settings"`.

### Task 6: Today paused card

**Files:**
- Modify: `lib/features/today/today_home_screen.dart`
- Test: `test/features/today/today_home_screen_test.dart`

**Interfaces:**
- Consumes: `TrackingSnapshot.paymentPaused`, `TrackingPlatform.openPaymentPauseSettings()`.

- [ ] **Step 1: Write failing tests:**
  - `pausedSnapshotShowsPausedCardNotPermissionWall`: the card title, body and button match Global Constraints, and the permission wall is absent.
  - `turnBackOnOpensDestination`.
  - `resumedSnapshotHidesCard`.
  - `pausedCardLargeTextNoOverflow`.
  - `pausedCardThemes` in light, dark and AMOLED.
- [ ] **Step 2: Run** `flutter test test/features/today/today_home_screen_test.dart` — expect FAIL.
- [ ] **Step 3: Implement.**
  - When `paymentPaused` is true, show the card where the permission wall would be.
  - Keep Rook in the Ready pose. Do not use Sleeping: this is a chosen pause, not a fault.
  - The existing resume refresh picks up the change when the user returns from Settings.
- [ ] **Step 4: Run** the Today tests and full `flutter test` — expect PASS.
- [ ] **Step 5: Commit** `git commit -m "Show payment pause card on Today"`.

### Task 7: Device verification and records

**Files:**
- Modify: `progress.md`, `docs/release/README.md` (version 2 checklist), `lib/features/settings/local_release_notes.dart` and `playstore/whats-new.md` (add "Pause Rooko for payment and banking apps from Quick Settings.")

- [ ] **Step 1:** Install a debug build on an Android 13+ device. Run each check:
  - Add the tile and pause from it: the service goes off, the tile shows paused, no permission prompt appears.
  - Open Rooko: Today shows the card.
  - Tap Turn back on: Rooko's Accessibility page opens. Enable it: the card and notification clear, and counting resumes in Reels.
- [ ] **Step 2:** Pause from the Settings row on a fresh install: the reason sheet appears, then the permission prompt. Deny: it still pauses with no notification. Repeat with Allow: the notification appears and clears on resume.
- [ ] **Step 3:** Play internal-test build on an Indian device with Google Pay: pause, pay, resume. Record whether Google Pay needed a phone restart.
- [ ] **Step 4:** On an Android 12 or lower device, confirm the Accessibility list opens.
- [ ] **Step 5:** Record the evidence in `progress.md` and the release checklist, then commit `git commit -m "Record Pause for payments verification"`.
