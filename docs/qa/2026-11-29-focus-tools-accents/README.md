# Focus tools accent check — 2026-11-29

Device: OPPO CPH2565, Android 15, Dark appearance. Installed with `flutter run -d b5637f72 --no-pub` and inspected using `adb` screenshots and UI hierarchy. This check opened Rooko's Focus tools list and all five sheets. It did not open Reels or Shorts.

| SRS ID | Acceptance behavior | Evidence | Result | Gap |
| --- | --- | --- | --- | --- |
| NFR-06 | App-themed headings, row icons, and important text remain legible | [Focus tools](focus-tools.png), [Creator shelf](creator-shelf.png), [Hashtag shelf](hashtag-shelf.png), [YouTube shelf](youtube-shelf.png), [Sleep routine](sleep-routine.png), [Daily count limit](daily-count-limit.png) | Instagram pink and gradient, YouTube red, and combined pink/red accents are visible; the five list row icons and arrows match their titles. Titles, key values, app names, and actions fit without clipping at device default text size. | Light, AMOLED, large text, and TalkBack were not checked on device. Automated contrast and layout checks cover theme and large-text variants. |
| FR-070, FR-078 | Focus tool sheets remain accessible without changing pause behavior | All five screenshots above; UI hierarchy showed each sheet's title and Close control | All five opened. Sleep routine and Daily count limit scroll within the viewport. No settings were edited. | Feed pause behavior was outside this UI check. |

The `flutter run` install disabled Rooko's Accessibility service on this OPPO. After screenshots, the service was restored in Android Accessibility settings. `settings get secure enabled_accessibility_services` returned `com.heykakaa.rooko/com.heykakaa.rooko.SelectedAppAccessibilityService`; `dumpsys accessibility` showed it bound. Rooko Settings showed **Accessibility access: On** and **Floating counter: Overlay access on**. The final Sleep routine and Daily count limit screenshots were retaken after restoration.

Follow-up: the Focus tools list screenshot was retaken after a hot reload of the colored row icons and arrows. Accessibility remained enabled.

## Settings Pro marker and row taps

The [Settings screenshot](settings-pro-crown.png) shows the crown beside Focus tools in Dark appearance. The UI hierarchy reported “Focus tools, Planned Pro feature, 5 tools”. The Settings page applies transparent ink feedback to option rows; trailing chevrons remain within their row tap targets.

After rebuilding and installing the debug APK in place on the OPPO, tapping the Focus tools title opened its page. Tapping the Appearance title opened the [appearance menu](settings-appearance-menu.png). The transient pressed frame was not captured on device. Widget checks cover full-row and chevron taps, transparent highlight configuration, and the crown at 200% text on a short screen. Android continued to list Rooko Accessibility as enabled.

Gold crown follow-up: [Settings on OPPO](settings-gold-crown.png) shows the planned Pro marker in gold after an in-place debug APK install. The Settings UI hierarchy still reported “Focus tools, Planned Pro feature, 5 tools”; Accessibility was On and the floating counter switch remained checked. Light and AMOLED gold are covered by widget and contrast checks, not device screenshots.
