# Purposeful Launch Implementation Plan

> **Status (2026-11-26): Superseded.** The separate Creator/Hashtag flow was removed from the UI after the user decided the direct shelves already cover its function. The remaining direct Focus tools entries are Creator shelf, Hashtag shelf, and Long video. This file is retained as the historical implementation plan; no Purposeful Launch screen is active.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Original goal:** Keep Purposeful Launch under Settings → Focus tools for opening saved Instagram creators or hashtags, and expose the shared YouTube destination/search screen as its own direct Long video entry.

**Architecture:** Flutter owns the Creator/Hashtag category picker, the direct Long video route, destination list/editor, local preferences repository, and browser fallback UI. The existing Creator and Hashtag shelves remain the source of Instagram data; the YouTube destination model/repository stores only user-saved video, playlist, and channel links. Kotlin revalidates YouTube URLs and issues package-targeted `ACTION_VIEW` intents for YouTube destinations and search queries.

**Tech Stack:** Flutter/Dart, SharedPreferences, typed Flutter–Kotlin MethodChannel, Android intents, `url_launcher`.

**Spec:** [Purposeful Launch design](../specs/2026-11-25-purposeful-launch-design.md)

## Historical route adjustment (2026-11-26)

- At this point in the earlier implementation, Purposeful Launch contained Creator and Hashtag choices, and Focus tools had a direct Long video entry to the existing YouTube destination screen.
- The later user decision removed Purposeful Launch entirely; see the superseded status at the top of this historical plan.
- The Long video route and its local data, validation, handoff, and fallback behavior remain active. This route change does not add Shorts filtering.

## Global Constraints

- Keep Rooko Android-first; web remains preview/tooling only.
- Keep every feature free; add no paid tier, entitlement, paywall, billing, purchase, or advertising.
- Add no Rooko permission, Rooko network request, Accessibility dependency, analytics data, tracking record, crash key, or sensitive log.
- Keep saved destination links and optional labels in private local preferences; do not persist or log one-time search text.
- Reuse the active Creator Shelf and Hashtag Shelf storage and launch behavior; do not duplicate their data.
- Do not filter Instagram recommendations or promise YouTube searches, channels, or playlists are Shorts-free.
- Use existing design tokens, accessible controls, Light/Dark/AMOLED themes, and 200% text behavior.
- Use neutral action glyphs for the Long video category; do not repurpose the existing YouTube Shorts logo as the YouTube long-video identity.
- Return to Today after a successful external-app handoff; retain the launch screen when the handoff fails so its fallback remains available.

## Review Focus

1. **Host and URL deception:** userinfo, ports, lookalike hosts, non-HTTPS, or malformed URLs must be rejected before persistence and again before Android intent creation. Pin in `youtube_destination_test.dart` and `YoutubeDestinationUrlValidatorTest.kt`.
2. **Shorts route distinction:** accept valid `youtu.be/<id>` and watch links; reject the explicit YouTube `/shorts/` route. Pin both sides in model/native validator tests.
3. **Transient search handling:** blank, control-character, or overlong queries are rejected; a valid query is passed as a typed argument and safely encoded for YouTube, while no preference or log contains it. Pin in `tracking_platform_test.dart`, `YoutubeSearchQueryValidatorTest.kt`, and `youtube_destination_screen_test.dart`.
4. **Missing target/browser:** failed or missing YouTube handoff exposes a browser URL; browser failure gives a clear unavailable state. Pin in `youtube_destination_screen_test.dart`.
5. **Navigation after handoff:** successful destination/app handoff returns to Today, while a failed handoff leaves fallback actions reachable. Pin in `purposeful_launch_screen_test.dart` and shelf screen tests.

---

### Task 1: YouTube destination model and local repository

**Files:**
- Create: `lib/core/models/youtube_destination.dart`
- Create: `lib/features/settings/youtube_destination_repository.dart`
- Test: `test/core/models/youtube_destination_test.dart`
- Test: `test/features/settings/youtube_destination_repository_test.dart`

**Interfaces:**
- Produces `YoutubeDestination.parse(String url, {String? label}) -> YoutubeDestination`, throwing `FormatException` for invalid input.
- `YoutubeDestination` exposes canonical `url`, display `label`, and `YoutubeDestinationKind { video, playlist, channel }`; `YoutubeDestination.searchUriFor(String query) -> Uri` constructs a transient HTTPS YouTube results URI and throws `FormatException` for empty or over-200-code-point text.
- `YoutubeDestinationRepository` uses preference key `rooko_youtube_destinations`; it exposes `Future<List<YoutubeDestination>> load()`, `Future<void> save(List<YoutubeDestination> destinations)`, `Future<bool> add(String url, {String? label})`, `Future<bool> replace(String existingUrl, String newUrl, {String? label})`, and `Future<bool> remove(String url)`.

- [x] **Step 1: Add model and repository tests**
  - `test('canonicalizes supported video, playlist, and channel URLs')` asserts canonical HTTPS URLs for accepted exact hosts and routes.
  - `test('accepts youtu.be video links and rejects Shorts routes')` asserts valid 11-character video IDs and rejection of `/shorts/`.
  - `test('rejects malformed and deceptive destination URLs')` asserts rejection of non-HTTPS, userinfo, ports, fragments, lookalike hosts, malformed IDs, and unknown paths.
  - `test('trims labels and derives a concise label when omitted')` asserts the 60-code-point label rule and generated type/identifier labels.
  - `test('builds a percent-encoded HTTPS search URI')` asserts correct encoding for Unicode text and reserved query characters.
  - Repository `test('preserves insertion order when loading saved destinations')`, `test('rejects duplicate canonical URLs on add and replace')`, `test('edits and removes saved destinations')`, and `test('ignores invalid and duplicate stored rows on load')` pin the local persistence contract.
- [x] **Step 2: Run the focused Dart tests and confirm they fail for missing APIs**

Run: `flutter test test/core/models/youtube_destination_test.dart test/features/settings/youtube_destination_repository_test.dart`

Expected: FAIL because the model and repository APIs do not exist yet.
- [x] **Step 3: Implement `YoutubeDestination.parse` and canonical URLs**
  - Accept only HTTPS URLs with no userinfo, non-default port, or fragment and the exact hosts listed above.
  - Accept `/watch?v=<11 URL-safe ID chars>` or `youtu.be/<11 ID chars>` for videos; `/playlist?list=<1–128 URL-safe chars>` for playlists; and `@handle`, `/channel/<id>`, `/c/<name>`, or `/user/<name>` for channels. Require exactly one `v` or `list` query value where relevant; reject duplicate required parameters.
  - Canonicalize video and playlist links to `https://www.youtube.com/watch?v=...` and `https://www.youtube.com/playlist?list=...`; canonicalize channels to `https://www.youtube.com/<path>`. Strip unrelated tracking query parameters.
  - Trim optional labels, limit them to 60 Unicode code points, and derive a concise type/identifier label when absent. Generate search URIs with `search_query` only; trim and reject empty search text and cap queries at 200 Unicode code points.
- [x] **Step 4: Implement ordered preference persistence**
  - Serialize only canonical URL and display label as JSON objects in the separate preference list.
  - Drop invalid/duplicate legacy entries on load while preserving the first occurrence and order; reject duplicate additions and replacements.
- [x] **Step 5: Run the focused Dart tests and confirm they pass**

Run: `flutter test test/core/models/youtube_destination_test.dart test/features/settings/youtube_destination_repository_test.dart`

Expected: PASS.
- [x] **Step 6: Commit the model and repository task**

Commit: `feat: add local YouTube destination storage`

### Task 2: Typed YouTube launch bridge

**Files:**
- Modify: `lib/core/platform/tracking_platform.dart`
- Modify: `android/app/src/main/kotlin/com/heykakaa/rooko/MainActivity.kt`
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/YoutubeDestinationUrlValidator.kt`
- Create: `android/app/src/main/kotlin/com/heykakaa/rooko/YoutubeSearchQueryValidator.kt`
- Create: `android/app/src/test/kotlin/com/heykakaa/rooko/YoutubeDestinationUrlValidatorTest.kt`
- Create: `android/app/src/test/kotlin/com/heykakaa/rooko/YoutubeSearchQueryValidatorTest.kt`
- Test: `test/core/platform/tracking_platform_test.dart`
- Modify: `test/features/today/today_home_screen_test.dart` (tracking platform fake)
- Modify: `test/features/progress/progress_screen_test.dart` (tracking platform fake)
- Modify: `test/features/onboarding/app_flow_screen_test.dart` (tracking platform fake)
- Modify: `test/features/settings/settings_screen_test.dart` (tracking platform fake)

**Interfaces:**
- Adds `TrackingPlatform.openYoutubeDestination(String url) -> Future<bool>` and `openYoutubeSearch(String query) -> Future<bool>`.
- Adds native MethodChannel methods `openYoutubeDestination(url)` and `openYoutubeSearch(query)`; both return true only after Android accepts `startActivity`.
- `YoutubeDestinationUrlValidator.canonicalize(String url) -> String?` revalidates canonical URL host/path/ID before intent dispatch.
- `YoutubeSearchQueryValidator.normalize(String? query) -> String?` trims, rejects blank/control-containing/over-200-code-point input, and supplies only the transient normalized query to the Intent builder.

- [x] **Step 1: Add Dart bridge tests**
  - `test('opens a canonical YouTube destination through the typed bridge')` asserts method `openYoutubeDestination` and its normalized `url` argument.
  - `test('opens a YouTube search through the typed bridge')` asserts method `openYoutubeSearch` and its trimmed `query` argument.
  - `test('rejects invalid destinations and search queries without invoking the channel')` asserts no native call for invalid URLs, empty text, control characters, or queries over 200 code points.
- [x] **Step 2: Add Kotlin validator tests**
  - `acceptsExactHttpsHostsAndSupportedRoutes` asserts accepted video, playlist, and channel URLs.
  - `acceptsYoutuBeButRejectsShortsRoutes` asserts the short video host is allowed and `/shorts/` is denied.
  - `rejectsUnsafeOrMalformedUrls` asserts HTTP, credentials, ports, fragments, lookalike hosts, unknown paths, and malformed identifiers are denied.
  - `YoutubeSearchQueryValidatorTest.acceptsTrimmedUnicodeSearchText` asserts ordinary and Unicode queries stay intact after trimming; `rejectsBlankControlAndOverlongSearchText` asserts those values fail validation.
- [x] **Step 3: Run focused tests and confirm they fail for missing bridge methods**

Run: `flutter test test/core/platform/tracking_platform_test.dart`

Expected: FAIL for the new calls until the bridge is implemented.
- [x] **Step 4: Implement typed Flutter methods**
  - Revalidate with the Dart model, invoke the matching native method with only `url` or `query`, and return false on platform-channel errors.
- [x] **Step 5: Implement Kotlin validation and intents**
  - Revalidate destination URLs before constructing an `ACTION_VIEW` intent explicitly restricted to `com.google.android.youtube`.
  - Validate search text through `YoutubeSearchQueryValidator`, build the URI with `Uri.Builder().appendQueryParameter("search_query", query)`, and target YouTube explicitly.
  - Return false for invalid input, missing target activity, or caught launch failure. Add no permissions and no query/content logs.
- [x] **Step 6: Run focused Dart and Kotlin tests**

Run: `flutter test test/core/platform/tracking_platform_test.dart`

Run from the `android/` directory: `gradlew.bat :app:testDebugUnitTest --tests com.heykakaa.rooko.YoutubeDestinationUrlValidatorTest --tests com.heykakaa.rooko.YoutubeSearchQueryValidatorTest`

Expected: PASS.
- [x] **Step 7: Commit the platform bridge task**

Commit: `feat: open YouTube destinations through typed bridge`

### Task 3: YouTube destination and search screen

**Files:**
- Create: `lib/features/settings/youtube_destination_screen.dart`
- Test: `test/features/settings/youtube_destination_screen_test.dart`

**Interfaces:**
- `YoutubeDestinationScreen` receives `YoutubeDestinationRepository`, `Future<bool> Function(String url) openYoutubeDestination`, `Future<bool> Function(String query) openYoutubeSearch`, `Future<bool> Function() openYoutubeApp`, and optional `Future<bool> Function(Uri uri) openInBrowser` and `VoidCallback onSuccessfulLaunch`.
- Successful handoffs call `onSuccessfulLaunch`; failed saved-link handoffs show URL plus browser fallback; failed searches show retry, browser search URL, and normal YouTube launch actions.

- [x] **Step 1: Add widget tests for empty, populated, edit, remove, duplicate, search, and fallback states**
  - `testWidgets('shows empty destination actions and normal YouTube launch')` asserts Add destination, Search YouTube, and Open YouTube normally.
  - `testWidgets('lists saved destinations in insertion order and supports edit/remove')` asserts the repository-backed list and actions.
  - `testWidgets('does not store a one-time search query')` asserts a successful search invokes only the typed bridge and does not write the preference key.
  - `testWidgets('offers browser fallback after destination handoff failure')` asserts the canonical URL is opened in the browser.
  - `testWidgets('offers search retry and browser fallback after search failure')` asserts query text is absent from storage/log output and browser failure reports unavailability.
  - `testWidgets('calls successful-launch callback only after accepted handoff')` asserts false handoff retains the screen and true handoff invokes the callback.
- [x] **Step 2: Run the focused widget tests and confirm they fail for the missing screen**

Run: `flutter test test/features/settings/youtube_destination_screen_test.dart`

Expected: FAIL because `YoutubeDestinationScreen` does not exist yet.
- [x] **Step 3: Implement the screen with current design-system components**
  - Display ordered saved video/channel/playlist destinations with add/edit/remove actions.
  - Add a transient search field/button; do not write query text to SharedPreferences or logs.
  - On saved-link failure, show the canonical URL and Open in browser. On query failure, offer Retry, Open in browser, and Open YouTube normally; show an unavailable message if browser handoff fails.
  - Use accessible labels, normal Android Back behavior, responsive scrolling, and existing monochrome tokens in all themes.
- [x] **Step 4: Run the focused widget tests and confirm they pass**

Run: `flutter test test/features/settings/youtube_destination_screen_test.dart`

Expected: PASS.
- [x] **Step 5: Commit the YouTube screen task**

Commit: `feat: add YouTube destination picker`

### Task 4: Purposeful Launch navigation and handoff return

**Files:**
- Create: `lib/features/settings/purposeful_launch_screen.dart`
- Modify: `lib/features/settings/focus_tools_screen.dart`
- Modify: `lib/features/settings/settings_screen.dart`
- Modify: `lib/features/settings/creator_shelf_screen.dart`
- Modify: `lib/features/settings/hashtag_shelf_screen.dart`
- Test: `test/features/settings/purposeful_launch_screen_test.dart`
- Modify: `test/features/settings/settings_screen_test.dart`
- Modify: `test/features/settings/creator_shelf_screen_test.dart`
- Modify: `test/features/settings/hashtag_shelf_screen_test.dart`

**Interfaces:**
- `PurposefulLaunchScreen` receives only the Instagram profile/hashtag/app openers, browser opener, and successful-handoff callback; category actions push the existing Creator and Hashtag screens.
- `FocusToolsScreen` receives the YouTube destination/search/app openers and pushes `YoutubeDestinationScreen` from its direct Long video row.
- `CreatorShelfScreen` receives optional `Future<bool> Function() openInstagramApp`, `bool showOpenAppNormally = false`, and `VoidCallback? onSuccessfulLaunch`; `HashtagShelfScreen` receives `bool showOpenAppNormally = false` and `VoidCallback? onSuccessfulLaunch`. Defaults preserve current direct-shelf behavior.
- `SettingsScreen._openFocusTools` passes YouTube bridge methods and normal-app launcher to `FocusToolsScreen`.

- [ ] **Step 1: Add integration widget tests**
  - `testWidgets('opens Purposeful Launch from Focus tools and shows Instagram categories')` asserts that Purposeful Launch offers Creator and Hashtag only.
  - `testWidgets('opens Long video directly from Focus tools')` asserts the direct route and Back navigation to Focus tools.
  - `testWidgets('reuses existing Creator and Hashtag shelf data')` seeds the existing preference keys and asserts there is no duplicate launcher storage.
  - `testWidgets('offers Add and Open normally for an empty Instagram shelf')` asserts both actions appear when reached through Purposeful Launch.
  - `testWidgets('returns to Today after a successful handoff')` asserts stack pop for a true launcher result.
  - `testWidgets('keeps fallback reachable after a failed handoff')` asserts no stack pop when launch returns false.
- [ ] **Step 2: Run focused integration tests and confirm they fail for the absent route/actions**

Run: `flutter test test/features/settings/purposeful_launch_screen_test.dart test/features/settings/settings_screen_test.dart test/features/settings/creator_shelf_screen_test.dart test/features/settings/hashtag_shelf_screen_test.dart`

Expected: FAIL for the new feature route and actions until implemented.
- [ ] **Step 3: Add the Purposeful Launch and direct Long video entries under Focus tools**
  - Use existing tokens and list-card navigation; add no Today shortcut or onboarding screen. Use `AppIcons.externalLink` as the neutral Long video action glyph and the app name in text.
- [ ] **Step 4: Implement two Instagram choices and the direct YouTube route**
  - Purposeful Launch pushes the existing Creator/Hashtag picker pages. The separate Long video row pushes the YouTube destination page.
- [ ] **Step 5: Return to Today only after successful handoff**
  - Pop the Rooko route stack to its Today root after a true target-app or browser handoff; keep the current route visible after false/failed handoff so fallback actions remain reachable.
- [ ] **Step 6: Run focused integration tests and confirm they pass**

Run: `flutter test test/features/settings/purposeful_launch_screen_test.dart test/features/settings/settings_screen_test.dart test/features/settings/creator_shelf_screen_test.dart test/features/settings/hashtag_shelf_screen_test.dart`

Expected: PASS.
- [ ] **Step 7: Commit the navigation task**

Commit: `feat: add Purposeful Launch to Focus tools`

### Task 5: Promote scope and update privacy/product records

**Files:**
- Modify: `docs/PRD.md` §4.4 and related build-order/status text
- Modify: `docs/SRS.md` §3.8 cross-reference and §3.9; add FR-075
- Modify: `docs/privacy-policy-google-sites.html`
- Modify: `context.md`
- Modify: `progress.md`

**Interfaces:**
- FR-075 specifies the Focus Tools category flow, saved destination validation/storage, package-targeted YouTube intents, transient search, return-to-Today behavior, and privacy/fallback acceptance evidence.

- [ ] **Step 1: Update PRD status, flow, limits, and build order**
  - Mark Purposeful Launch and direct Long video active alongside Creator/Hashtag shelves; keep the remaining focus concepts exploratory. Keep Today shortcut outside this scope.
- [ ] **Step 2: Add SRS FR-075 and update the §3.8 activation cross-reference**
  - Cover URL rules, one-time queries, insertion-order local storage, empty/failure states, normal app route, no permission/network/analytics, no Shorts-free claim, and acceptance evidence.
- [ ] **Step 3: Update the local policy source and durable project records**
  - Disclose user-saved YouTube URLs and optional labels as local data. Update context/progress to reflect approved active scope, implementation, verification, and any remaining gaps. Do not publish the policy or change external accounts.
- [ ] **Step 4: Review scope consistency and whitespace**

Run: `git diff --check`

Expected: exit 0 and no conflicting status/count references across PRD, SRS, context, progress, and local policy source.
- [ ] **Step 5: Commit product and privacy records**

Commit: `docs: activate Purposeful Launch requirements`

### Task 6: Final acceptance review

**Files:**
- Review: changed Flutter and Kotlin sources, product records, privacy source, and acceptance evidence in `progress.md`.

- [ ] **Step 1: Run the complete Flutter test suite**

Run: `dart format lib/core/models/youtube_destination.dart lib/core/platform/tracking_platform.dart lib/features/settings/youtube_destination_repository.dart lib/features/settings/youtube_destination_screen.dart lib/features/settings/purposeful_launch_screen.dart lib/features/settings/focus_tools_screen.dart lib/features/settings/settings_screen.dart lib/features/settings/creator_shelf_screen.dart lib/features/settings/hashtag_shelf_screen.dart test/core/models/youtube_destination_test.dart test/features/settings/youtube_destination_repository_test.dart test/features/settings/youtube_destination_screen_test.dart test/features/settings/purposeful_launch_screen_test.dart test/features/settings/settings_screen_test.dart test/features/settings/creator_shelf_screen_test.dart test/features/settings/hashtag_shelf_screen_test.dart test/core/platform/tracking_platform_test.dart`

Expected: all listed Dart files are formatted.

- [ ] **Step 2: Run the complete Flutter test suite**

Run: `flutter test --no-pub`

Expected: PASS.
- [ ] **Step 3: Run Flutter analyzer**

Run: `flutter analyze --no-pub --no-fatal-infos`

Expected: exit 0; report existing info-level notices separately.
- [ ] **Step 4: Build the Android debug APK**

Run: `flutter build apk --debug --no-pub`

Expected: successful APK build.
- [ ] **Step 5: Review device and accessibility behavior**
  - On OPPO CPH2565, confirm installed YouTube opens a saved destination and a search, successful handoff returns to Today, and browser fallback works when the target app is unavailable. Check Accessibility off, consent declined, Light/Dark/AMOLED, 200% text, TalkBack, and Back navigation.
  - Record exactly what was observed. A successful intent return only proves handoff; do not claim a destination screen or Shorts-free results without visual evidence.
- [ ] **Step 6: Record final evidence and commit**
  - Update `progress.md` with exact commands/device/version/results and unresolved gates.
  - Commit: `docs: record Purposeful Launch acceptance evidence`

---

## Self-review

- **Spec coverage:** categories, existing Instagram data/fallbacks, YouTube URLs and searches, local persistence, return-to-Today, privacy, free scope, themes, accessibility, and policy-source disclosure each map to a task.
- **Step scan:** each task has focused failing behavior, an implementation boundary, and a pass step; model, repository, native validation, bridge, and UI interfaces are named consistently.
- **Type consistency:** Dart uses `YoutubeDestination`, `YoutubeDestinationRepository`, `openYoutubeDestination`, and `openYoutubeSearch`; Kotlin uses `YoutubeDestinationUrlValidator` and `YoutubeSearchQueryValidator` and exposes matching MethodChannel method names.
- **Review focus:** all five edge classes above have an owning test and acceptance behavior.
- **Proportion:** plan is limited to the storage, platform bridge, UI/navigation, product records, and acceptance work required by the approved design.
