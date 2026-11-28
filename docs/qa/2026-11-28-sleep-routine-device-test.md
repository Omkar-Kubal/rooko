# Sleep Routine device test (2026-11-28)

Device: OPPO CPH2565, Android 15, debug Rooko `1.0.0`. Targets: Instagram `457.0.0.55.73`, YouTube `21.47.483` (both use estimated Sleep feed recognition). The user approved accepting the Sleep Routine disclosure and running a temporary schedule (Instagram + YouTube, Saturday 16:00–17:30). The agent drove the phone with adb taps and screenshots; Android's own install confirmation and Accessibility toggle were left to the user.

## Results

| Check | Result |
| --- | --- |
| Target rows show "Feed recognition is estimated for this version." | Pass |
| Preview, disclosure (best-effort wording), enable saves schedule + `disclosure_accepted_v2` | Pass |
| Instagram Home / YouTube Home not paused | Pass |
| Instagram Reels paused: copy, Rook, countdown to 17:30, touches blocked | Pass (after fix: one window within 1 s, stable for 10 s) |
| Android Back from Reels clears the pause | Pass after fix (0 windows) |
| Return to Rooko closes pause and opens Rooko | Pass |
| YouTube Shorts paused ("YouTube Shorts are paused", one window) | Pass |
| Cancel tonight closes pause, stores `2026-11-28`, no re-pause on Shorts or Reels; preview moves to Dec 5 | Pass |
| Schedule turned off afterwards (`enabled:false`) | Done |

## Defects found and fixed

1. **Stacked, unremovable pause windows (critical).** `SleepRoutinePauseOverlay.isShowing` used `isAttachedToWindow`, which becomes true only on a later frame. Repeated feed events re-added the window; `hide()` skipped unattached views, leaving orphans. Observed 10+ full-screen windows with a frozen countdown that blocked the whole phone, including OPPO's install screen, until Rooko was force-stopped. Fix: track the window from a successful `addView`; `hide()` always removes it. `SleepRoutinePauseOverlayTest` (3 Robolectric cases) fails on the old code and passes now.
2. **Unreadable dark-theme text buttons.** `TextButton` used `primary` (`#303030` control fill) on dark dialogs (time picker Cancel/OK, disclosure Not now, Settings Open Settings). Fix: `AppTheme.textButtonTheme` uses the theme text color. Verified on device.
3. **Day chip wrap (minor).** The selected chip's checkmark widened it onto a second row. Fix: `showCheckmark: false` (filled selected style remains). Flutter tests pass; not yet installed on the device.

## Open observations

- After leaving YouTube, a vertical video continued in YouTube's picture-in-picture window over Rooko. Sleep Routine does not watch PiP windows, so leaving via Return to Rooko or Home may let a Short keep playing. Not fixed.
- Resolved later the same day: the status line now names a canceled night (`cancelledTonight`), verified on the device.
- Resolved for development: Accessibility loss followed force-stops (`flutter run` force-stops before install; Android removes a force-stopped package's Accessibility service). `tool/dev/Install-RookoDebug.ps1` installs without a force-stop; an install through it kept the service enabled and bound. A user force-stop from Android Settings still turns it off, and the app cannot re-enable itself.
- Evidence covers one device and one version of each app; estimated recognition remains best-effort.
