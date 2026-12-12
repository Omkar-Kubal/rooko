# Sleep Routine overlay feasibility spike

## Current result

The OPPO CPH2565 / Android 15 physical checks pass for overlay appearance on Instagram and YouTube, Return to Rooko, edge-back, Home, and non-target exclusion. The hardware Back key did not navigate. Task 1 remains incomplete under the approved plan because its second-device, service-disconnect, and TalkBack checks are outstanding. The user declined enabling Rooko Accessibility on the API 36 emulator, so Tasks 2–6 remain gated.

## OPPO CPH2565 / Android 15

- Rooko Accessibility was manually enabled by the user after installing the current debug APK.
- Instagram entry produced the full-screen `TYPE_ACCESSIBILITY_OVERLAY` window titled `Rooko sleep routine pause` while Instagram was top resumed.
- Tapping Return to Rooko opened `MainActivity`; WindowManager no longer listed the pause overlay.
- The system Back key left Instagram foregrounded and the overlay attached.
- An edge-back gesture returned to the preceding Settings app and removed the overlay.
- Home moved to the Android launcher and removed the overlay.
- YouTube entry produced the overlay; tapping Return opened Rooko and removed it.
- Settings did not show the overlay.
- No Instagram feed content was inspected. Temporary feed screenshots/UI dumps were deleted; no raw feed content is retained here.

## Overlay permission

Rooko already declares `SYSTEM_ALERT_WINDOW` for the existing floating counter; this spike added no permission. The pause surface uses `TYPE_ACCESSIBILITY_OVERLAY`. The OPPO's existing `SYSTEM_ALERT_WINDOW` app-op is allowed, so OPPO alone does not prove independence from that grant. The API 36 emulator's app-op is denied, but the user declined enabling Rooko Accessibility there, so the independent-permission test was not run.

## Source and build

- The spike is debug-only and reads foreground package/window events only; the count detector is disabled while the spike is active.
- The current source ignores Rooko, null-package, and Android System UI window-state events and marks the overlay not focusable, so a transient navigation event does not remove it.
- Return to Rooko and Temporary break controls have accessible labels in source. TalkBack was not exercised.
- The service's interruption/disconnection paths call the overlay hide method, but removal on service disconnect was not verified on-device.
- `flutter run -d b5637f72 --no-pub` built and installed the current debug APK; the user completed OPPO's normal Install Guide and manually re-enabled the service.

## API 36 emulator

- AVD `RookoSleepRoutineApi36`, Android 16 / API 36, YouTube installed, current debug APK installed.
- `SYSTEM_ALERT_WINDOW` app-op is denied.
- The user declined enabling Rooko Accessibility; no emulator overlay result is claimed.

## Gate decision

Do not implement the schedule, persistence, service transitions, editor, or product-scope promotion until the second-device, service-disconnect, and TalkBack checks pass or the user explicitly waives those gates.
