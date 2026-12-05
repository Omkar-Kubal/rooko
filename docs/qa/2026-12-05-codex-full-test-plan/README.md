# Rooko 1.0 full test plan for Codex (2026-12-05)

Hand this file to Codex. It is a test-only task: do not change app code, product documents, or Play Console. If a test fails, record it and keep going.

## Ground rules

- Read `AGENTS.md`, `context.md`, and `progress.md` first.
- The device is an Android phone connected over `adb` (the OPPO CPH2565 / Android 15 serial is `b5637f72`). Use other connected devices if present and record each one's model and Android version.
- Do not record, save, or paste feed content (video frames with faces, captions, comments, usernames other than test fixtures). Screenshots of Rooko's own screens are fine. Crop or blur any feed visible behind an overlay.
- Never enter real payment details. Billing tests use license-tester accounts only, from an internal testing track install.
- A force-stop of Rooko can turn its Accessibility service off. After any force-stop, check `adb shell settings get secure enabled_accessibility_services` and ask the user to re-enable it if needed.
- In this sandbox, Gradle needs `JAVA_HOME` and `TMP`/`TEMP`/`-Dorg.sqlite.tmpdir` set to a writable folder (see `progress.md`).

## Builds to test

1. **Release candidate:** `flutter build apk --release` (or the signed `.aab` through bundletool once release signing exists). Most checks run here.
2. **Pro-unlocked debug:** `flutter build apk --debug --dart-define=ROOKO_TEST_PRO_UNLOCK=true`, only for Focus tools behavior when billing is not yet live.
3. **Internal testing track install:** only for section G (billing). Skip that section and mark it Blocked if the track does not exist yet.

## A. Automated gates

1. `dart format --output=none --set-exit-if-changed lib test`
2. `flutter analyze` (expect only the 3 known Rive deprecation infos in `rook_mascot.dart`)
3. `flutter test`
4. `cd android; .\gradlew testDebugUnitTest` (Robolectric/Room failures caused by the sandbox temp folder or Windows Application Control count as Environment-blocked, not Fail; list them by name)
5. `flutter build apk --release` succeeds and the APK installs and launches.

## B. Fresh-install onboarding (release build)

Clear data first: `adb shell pm clear com.heykakaa.rooko`.

1. All eight onboarding questions accept an answer; the screen-time question changes the small Rook to Ready, Strained, Injured, Queasy in option order.
2. The five-page story plays, including "Over the next 10 years", with the particle sphere moving between pages.
3. Shield bridge, then the four Pro showcase videos: each plays silently, Continue moves to the next, Skip goes to the privacy explanation. No purchase, permission, or consent prompt appears.
4. Installed Instagram and YouTube are preselected.
5. Accessibility disclosure and consent; the guide appears before Android Settings; returning verifies the grant.
6. Optional floating counter: guide before overlay Settings; returning verifies the grant. Also test declining it.
7. Final handoff opens the selected app or Today.
8. On Today, the first-run welcome appears; closing it opens the Pro paywall once; Close returns to Today.

## C. Counting (release build)

For Instagram Reels and YouTube Shorts separately, record app version and results:

1. Swipe 30 items while keeping a hand tally. Record Rooko's count. Report counted, actual, missed, and repeated.
2. Stay still on one item for 60 seconds: count must not rise.
3. Leave the feed and come back to the same item: no double count.
4. Floating counter shows the same combined number as Today.
5. Rook pose changes at 50, 100, 150, 200 (use an existing high-count day if reaching it by swiping is impractical; record which).
6. Progress Day: the hour bar for the test hour exists; selecting it shows counted times. Week: today's bar matches Today.
7. Observed time increases while a feed is foregrounded and does not grow while the phone is locked.

## D. Robustness

1. Turn Rooko Accessibility off: Today shows Sleeping and the access banner; counting stops.
2. Turn it back on: counting resumes without restarting Rooko.
3. Reboot the phone: the service rebinds and counting resumes.
4. Airplane mode, cold start: app opens, counting works.
5. Update or reinstall YouTube in place (`pm install-create -r` with the phone's own APK splits): Rooko keeps running, the day's coverage reason changes, and counting still works afterward. This needs Accessibility on (it was not checked on device before).
6. Midnight rollover: set the device to 23:58 with automatic time off, swipe across midnight, then restore automatic time. Today resets; yesterday keeps its total.
7. Revoke overlay permission while the counter is visible: it disappears, no crash.

## E. Focus tools (Pro-unlocked debug build)

1. Without Pro (release build): Settings → Focus tools opens the paywall; Close returns to Settings.
2. Creator shelf, Hashtag shelf: add, open in Instagram, remove.
3. YouTube shelf: add a channel, a video, a playlist, a `/live/` link; reject a YouTube Music link; open each.
4. Sleep routine: set a window starting 2 minutes from now; at the start, Reels/Shorts feeds pause, messages and search stay usable; Cancel tonight lifts it.
5. Daily count limit: set 10, swipe past it; both apps' feeds pause; Return to Rooko opens the sheet; Unblock for today lifts the pause.
6. Turn off Pro (reinstall without the define): pauses stop, saved settings remain, rows show PRO chips.

## F. Themes, TalkBack, large text (not yet checked on device)

On Today, Progress (Day and Week), Settings, Focus tools list and all five sheets, the paywall, and the welcome sheet:

1. Light, Dark, and AMOLED: screenshot each screen; check for unreadable text, invisible controls, and wrong surfaces.
2. Font size at the largest system setting plus Display size largest: no clipped or overlapping text, all actions reachable.
3. TalkBack on: every control has a spoken name; Progress and Settings icons are reachable; Back works; the Day graph hour can be changed with TalkBack adjust gestures; paywall plans and Restore are reachable.
4. Turn on Remove animations: onboarding particles and Rook use static fallbacks; showcase shows posters.

## G. Billing (internal testing track, license tester)

Mark Blocked if Play products or the track do not exist.

1. Paywall shows Play's prices and the Yearly trial label; no hard-coded price.
2. Buy Monthly, Yearly (trial starts), and Lifetime on separate tester accounts or after refunds.
3. Pending purchase (license tester "slow test card"): Pro does not unlock until it completes.
4. Cancelled purchase: no unlock.
5. Restore after uninstall/reinstall.
6. Subscription cancel and expiry: Pro locks on next launch or resume.
7. Offline launch with cached Pro: stays unlocked.
8. Automatic paywall: not shown to Pro users; for non-Pro, not again within 8 days (advance the clock to check day 8).
9. Promo code redemption, if one exists: Pro unlocks after reconcile.
10. Confirm `adb logcat` contains no purchase tokens or order IDs.

## H. Privacy checks

1. `adb logcat` during counting: no feed labels, captions, usernames, or item identifiers.
2. Help & Feedback diagnostic preview excludes counts, times, device IDs, and labels.
3. Settings → Privacy Policy opens https://sites.google.com/view/rooko/home.

## Report format

Write `docs/qa/<date>-codex-full-test/README.md`:

- Header: date, builds (versionName/versionCode, release or debug, defines), devices (model, Android version), Instagram and YouTube versions.
- One table per section: ID, check, result (Pass / Fail / Blocked / Environment-blocked / Not run), evidence (screenshot path or command output line), notes.
- For counting: a table per app with actual, counted, missed, repeated, precision, recall.
- A Failures list ranked by severity (Release blocker, Major, Minor), each with steps to reproduce.
- What was not tested and why.
- Store screenshots under the same folder. Then add a short entry to `progress.md` linking the report.
