# Compact Focus tools sheets — OPPO check (2026-11-29)

- Device: OPPO CPH2565, Android 15 (API 35), 1080×2400, Dark appearance.
- Build and launch: `flutter run -d b5637f72 --no-pub` built `build/app/outputs/flutter-apk/app-debug.apk`, installed it, and launched Rooko. App data was retained.
- Route: Today → Settings → Focus tools → each of the five sheets. Android Back dismissed each sheet to Focus tools. No saved Focus tool values were edited.

| Requirement | Device observation | Evidence | Remaining check |
| --- | --- | --- | --- |
| FR-073/074/076: shelves fit content | Creator, Hashtag, and YouTube sheets stopped above the top of the viewport according to their saved content, without a forced full-height blank area. | [Creator](creator-shelf.png), [Hashtag](hashtag-shelf.png), [YouTube](youtube-shelf.png) | Empty shelf and 200% text were covered by widget tests, not this device session. |
| FR-077: Sleep routine content scrolls | The editor reached the viewport cap; a swipe exposed the bottom Save changes action. | [Top](sleep-routine.png), [Bottom](sleep-routine-bottom.png) | TalkBack and large text on device. |
| FR-078: Daily count limit fits available content | The editor rendered to the viewport cap with its current 200-limit content and no visible overflow. | [Daily count limit](daily-count-limit.png) | Other status states, TalkBack, and large text on device. |

The [Focus tools page](focus-tools.png) shows all five entries. `flutter test --no-pub test/features/settings/settings_screen_test.dart` passed 19/19 after the device run, including the 432×640, 200% text scroll check. Installing the APK switched Android Accessibility off on this OPPO; it was restored through Android Settings, and `enabled_accessibility_services` again listed `com.heykakaa.rooko/.SelectedAppAccessibilityService`. The floating counter preference was also restored to On with overlay access On. No Reels or Shorts feed was opened, and this check does not establish feed recognition or pause behavior.
