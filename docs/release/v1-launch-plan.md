# Rooko plan: from "95% ready" to live on Google Play

Written 2026-12-05. This file covers app development and release only.
- Content (reels, scripts, captions): `D:\marketing\INDEX.md` (calendar: `D:\marketing\calendar.md`)
- Website: `D:\heykakaa-web\website-plan.md`

## 1. Purpose

Ship Rooko 1.0 to Google Play production on a chosen **launch day (L)**. That day the Build Series posts "Day 16: It's live". On L:
- Rooko installs from the Play Store and counts Reels and Shorts correctly on current Instagram and YouTube versions.
- Pro sells through Play Billing.
- Instagram followers can redeem a follower promo code.

Nothing gets announced before the app is actually live.

## 2. Context (as of 2026-12-05)

| Item | State |
|---|---|
| App | Rooko, `com.heykakaa.rooko`, Flutter + Kotlin, `minSdk 29`, version `1.0.0+1` |
| Counting | AccessibilityService (`scroll_accessibility_service`) plus a signed remote detector registry. The registry URL comes from Gradle property `rookoDetectorRegistryUrl`, the public key from `DETECTOR_REGISTRY_PUBLIC_KEY_BASE64`. |
| Counter status | **Works, per the user (2026-12-05): manually tested on 4 devices.** Counting runs on the automatic estimated counter (consent only, release builds included). The registry has no validated profiles; docs updated 2026-12-05. |
| Permissions | `INTERNET`, `SYSTEM_ALERT_WINDOW` (floating counter), Accessibility service |
| Pro | `rooko_pro` (base plans `monthly` ₹49, `yearly` ₹129 with a 1-month trial) and `rooko_pro_lifetime` ₹199; USD $3.99 / $9.99 / $19.99 (revised 2026-12-05). See `docs/strategy/2026-11-29-rooko-pro-pricing.md`. |
| Analytics | `firebase_analytics`, `firebase_crashlytics` |
| Release signing | **Not set up.** `android/app/build.gradle.kts` signs `release` with the debug key (`signingConfig = signingConfigs.getByName("debug")`). |
| Privacy policy | `https://sites.google.com/view/rooko/home` (hard-coded in the app) |
| Store listing | `playstore/about-this-app.md`, `playstore/feature-graphic.png`, `playstore/phone-01…08.png` |
| Play account | Organization account, so there's no 12-tester / 14-day closed-test rule |
| Working tree | Uncommitted changes in `AGENTS.md`, `context.md`, `docs/PRD.md`, `docs/SRS.md`, `progress.md`, `pubspec.*`, `playstore/about-this-app.md`, `lib/features/onboarding/app_flow_screen.dart`, plus untracked assets |

Project rules in `AGENTS.md` still apply. Never add ads. Show only prices Play returns. Never log purchase tokens. Never shame the user. Rook's expressions describe Rook, not the user.

## 3. Agenda

| # | Milestone | Target |
|---|---|---|
| M1 | Docs match reality; working tree committed | L − 10 |
| M2 | Counter acceptance passes on a **release** build | L − 9 |
| M3 | Signed release `.aab` built | L − 8 |
| M4 | Play Console fully set up (listing, policy forms, products) | L − 8 |
| M5 | Internal testing track: install, billing and promo code tested end to end | L − 7 |
| M6 | Production release submitted with managed publishing on | **L − 7** at the latest |
| M7 | Approved and held; published on L | L |
| M8 | Week-1 monitoring | L to L + 7 |

**Why L − 7:** apps that declare an AccessibilityService for a purpose other than helping users with disabilities get a manual policy review. It can take days, and rejections are common. Pick L only once M6 is submitted, then tell the content side. Day 15 (pricing) can wait a few days if review runs long.

## 4. Full process, step by step

### Step 1: Sync the docs and freeze (M1)

1. Record in `context.md` and `progress.md` which Instagram and YouTube versions and which phones now have production profiles, and the date of the acceptance evidence.
2. Remove or rewrite every "zero production profiles" or "unavailable for counting" line that's now false. Do the same in `docs/PRD.md` and `docs/SRS.md`.
3. Review the uncommitted diff and commit it in logical commits. Keep `android/.tmp/`, `assets.zip`, keystores and `key.properties` out of git.
4. Tag the freeze: `git tag rooko-1.0.0-rc1`.

### Step 2: Counter acceptance on a release build (M2)

The estimated counter runs in release builds after consent. Run acceptance on `--release` anyway, because R8 and signing differ from debug.

1. Confirm the live registry serves signed production profiles for the **current** Play versions of Instagram and YouTube. Check each app's version on the test phones.
2. On each test phone (aim for 3 device families, per the SRS gate), do a clean install of the release build:
   1. Complete onboarding, give Accessibility consent, give overlay permission.
   2. Swipe a counted batch of Reels and Shorts, and compare against a hand tally.
   3. Pass bar: ≥98% precision, ≥90% recall, zero repeats while stationary.
   4. Check that leaving and re-entering the feed doesn't double count.
   5. Check the floating counter matches Today.
   6. Check that Rook's state changes at 50, 100, 150 and 200.
3. Edge cases:
   - Instagram or YouTube updates to a version with no profile: the app must say "Not supported" and must not count wrongly.
   - Accessibility turned off: Today shows Sleeping.
   - Reboot: counting resumes.
   - Midnight: the count rolls over.
   - Airplane mode: the last good registry is used.
4. Save the evidence in `docs/qa/<date>-release-acceptance/`.

### Step 3: Release signing and build (M3)

1. Create an upload keystore if Rooko doesn't have one. **Back it up in two places off this PC.** Losing it blocks updates unless you reset the upload key through Play support.
2. Done 2026-12-05: `android/app/build.gradle.kts` signs `release` from `android/key.properties` (git-ignored; keys `storeFile`, `storePassword`, `keyAlias`, `keyPassword`) and falls back to the debug key only when that file is missing. RevenueCat key: `--dart-define-from-file=dart_defines.json` (git-ignored; template `dart_defines.example.json`).
3. Check R8/minify keeps the AccessibilityService, BuildConfig fields and Billing classes. Do a release smoke test after step 4.
4. Build:
   ```powershell
   flutter build appbundle --release -P rookoDetectorRegistryUrl=<production registry URL>
   ```
   Pass the registry public-key property the same way the current build expects it.
5. Install the release build on a phone:
   ```powershell
   bundletool build-apks --bundle=build/app/outputs/bundle/release/app-release.aab --output=rooko.apks --connected-device --ks=<upload keystore>
   bundletool install-apks --apks=rooko.apks
   ```
   Or use the internal testing track in Step 5. Then repeat a short version of Step 2: onboarding, 20 swipes, the floating counter.

### Step 4: Play Console setup (M4)

1. **App:** create Rooko under the organization account if it doesn't exist. The package is `com.heykakaa.rooko`. It's free with in-app purchases.
2. **Store listing:**
   - Text from `playstore/about-this-app.md`. Check the name is "Rooko" and the copy doesn't claim accuracy beyond what Step 2 measured.
   - Graphics from `playstore/`.
   - Category: Productivity (user decision 2026-12-05).
   - Contact email and website `https://www.heykakaa.com/projects/rooko` (see the website plan).
3. **Privacy policy URL:** `https://sites.google.com/view/rooko/home`. Re-read it against what the app collects now, including Firebase Analytics and Crashlytics, the observed-time metric and the remote registry download.
4. **Data safety:** declare Analytics and Crashlytics data, purchase history via Play, and on-device-only count storage. It must match the privacy policy and the in-app disclosure word for word in meaning.
5. **Accessibility API declaration** (Policy, App content):
   - Explain that Rooko uses AccessibilityService to recognize Instagram Reels and YouTube Shorts feeds and count items, for the user's own self-monitoring, and that it is not an accessibility tool.
   - Show that the in-app prominent disclosure appears before the system Accessibility settings, and that consent is affirmative.
   - Record and attach a **demo video**: open Rooko, the disclosure, consent, enabling the service in Settings, counting on Reels and Shorts, the floating counter.
   - This is the highest-risk item for approval.
6. **Other App content forms:**
   - Content rating questionnaire.
   - Target audience: 13+ or 18+. Don't target children.
   - Ads: no.
   - News: no. Government: no.
   - Health apps declaration if asked. Rooko is self-monitoring, not medical.
7. **Monetization:**
   - Create `rooko_pro` with base plans `monthly` and `yearly`, and the 1-month free-trial offer on `yearly` only. Mark `yearly` backwards compatible.
   - Create `rooko_pro_lifetime`.
   - Set India prices by hand: ₹49, ₹129, ₹199. Use USD base $3.99 / $9.99 / $19.99. Lower prices by purchasing power for price-sensitive markets, per the pricing doc.
   - Turn on grace period and account hold for `rooko_pro`.
8. **Follower promo code (needs your decision):** this adds an offer to the approved launch plan ("launch with three things only").
   - Play promo codes either give a one-time product free or give free time on a subscription. They don't give a percentage discount.
   - Proposed: one custom subscription code, for example `KAKAA`, for N days of free Pro, limited count, valid L to L + 14.
   - Check what Play Console offers for subscriptions on the day. Record the decision in `docs/strategy/`.
9. **License testers:** add your Google account and testers so test purchases don't charge real money.

### Step 5: Internal testing track (M5)

1. Upload the `.aab` to Internal testing and install from the Play link on 2 phones.
2. **Tests:**
   - Every Step 2 check, run quickly.
   - **Billing:** buy monthly, yearly (the trial starts) and lifetime with license-tester test cards.
   - **Restore** after reinstall.
   - **Cancel the subscription:** Pro locks after expiry.
   - **Paywall:** shows automatically after the first-run welcome and only every 8 days after that. Focus tools hard paywall from Settings.
   - **Prices** shown match Play, with no hard-coded values.
   - **Promo code:** redeem it in the Play Store, open Rooko, and Pro unlocks after reconcile.
   - **Crashlytics:** a test crash in a non-release build only arrives in the console. No crash in release.
   - **Pre-launch report:** read the automated report. Fix crashes and accessibility warnings.
3. Fix issues, bump `versionCode` and re-upload. Repeat until the run is clean.

### Step 6: Submit to production (M6)

1. In Publishing overview, turn **managed publishing on**. Google approves, and you choose the exact minute it goes live.
2. Create the production release with the same `.aab` that passed internal testing.
   - Release notes: "First release."
   - Countries: all, or start with India plus a few; your choice.
   - Rollout 100%. The audience is small, so staged rollout gains little.
3. Submit, then watch Policy status and email daily. If the Accessibility declaration is rejected:
   1. Read the exact reason.
   2. Fix the disclosure, the video or the description.
   3. Resubmit the same day.
   4. Move L, and tell the content side.

### Step 7: Launch day (L)

1. Morning: in Publishing overview, publish the approved release.
2. Check it on the live listing from a phone not signed in as a tester: install, onboard, count, buy a real Pro if you like, then refund it from the order in Play Console.
3. Turn on the promo code if it's scheduled.
4. Hand over to content and website:
   - Play link live.
   - Website switches to "Get it on Google Play".
   - The FIRST-comment DM list gets the link and code.
   - Day 16 reel goes out at 8 pm.

### Step 8: Week 1 (M8)

- **Daily:** check Crashlytics, Android vitals (ANR and crash rate), new reviews (reply to all), and Pro purchases.
- **Every Instagram or YouTube update:** check the registry still has a profile. Unsupported versions must show "Not supported". Add profiles through the registry only after they pass the accuracy gate, with no app update needed.
- **On L + 7:** write a short note in `progress.md`: installs, onboarding completion if tracked, Pro sales, top 3 feedback items. These feed Day 17 and v1.1.

## 5. Checks (gate before each milestone)

| Gate | Check |
|---|---|
| M1 | Docs say what the app actually does. No stale "no production profiles" lines. Tree clean. |
| M2 | Release-build acceptance numbers recorded and passing on ≥3 device families |
| M3 | `.aab` signed with the upload key, not the debug key. Keystore backed up twice. `key.properties` not in git. |
| M4 | Every App content form is green. Data safety = privacy policy = in-app disclosure. Accessibility video attached. |
| M5 | All internal-track tests pass. Pre-launch report has no crashes. |
| M6 | Managed publishing is on before you submit |
| L | Live listing installs and counts on a non-tester phone |

## 6. Tests and commands

```powershell
dart format lib
flutter analyze
flutter test
cd android; .\gradlew testDebugUnitTest; cd ..
flutter build appbundle --release -P rookoDetectorRegistryUrl=<url>
```

Known limit: on this PC, Windows Application Control blocked Robolectric's `libandroid_runtime.dll`. 17 Room/Robolectric tests failed for that reason, not because of code. Run them on another machine or CI, or note them as environment-blocked. Device acceptance (Step 2) is the real gate for counting.

## 7. Decisions

Made by the user on 2026-12-05:

- **Launch day L:** right after the Sync Spend store listing finishes (today or tomorrow). Play's Accessibility policy review can still delay the actual go-live; use managed publishing.
- **Countries:** all countries at launch.
- **Category:** Productivity.
- **Server-side purchase verification:** use RevenueCat.
- **Counting acceptance:** the user manually tested counting on 4 devices and reports that all count correctly.

Still open:

1. Optional: a wheel of several codes (for example KAKAA30/60/90) revealed outside the app.
2. Decided 2026-12-05: prices ₹49 / ₹129 / ₹199 and $3.99 / $9.99 / $19.99, 1-month yearly trial, promo code `KAKAA` (60 days, yearly, 3 months, no practical limit). See the pricing note.
