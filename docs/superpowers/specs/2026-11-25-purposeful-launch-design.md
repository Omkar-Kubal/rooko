# Purposeful Launch design

**Status:** Superseded and deferred (2026-11-26). The separate Purposeful Launch screen and Creator/Hashtag pickers were removed after the user decided the direct shelves already cover those destinations. Focus tools now exposes Creator shelf, Hashtag shelf, and the direct Long video entry. This document preserves the earlier design and implementation decisions as history.

## Intent

Purposeful Launch gives a user a deliberate way to start Instagram from a saved creator or saved topic, instead of making an unplanned app launch the only path. A separate Long video entry on Focus tools opens saved YouTube destinations or a one-time YouTube search. The active Creator Shelf and Hashtag Shelf already provide local Instagram destinations and launch fallbacks.

## Source classification and product references

- **REA observation:** None used for this design.
- **User-approved Rooko requirement:** Purposeful Launch is active with Creator Shelf and Hashtag Shelf. It reuses the existing Instagram shelves through Creator and Hashtag paths.
- **Implementation decision:** Creator and Hashtag use selection-only pickers; tapping one saved row launches that destination, while Add or Manage opens the existing shelf manager. The direct shelf entries remain management screens. YouTube destinations remain local and one-time search remains transient on the separate Long video entry.
- **User feedback (2026-11-26):** The original Creator/Hashtag category routes landed on the same management screen as the direct shelf entries. The selection-only picker and separate management action resolve this duplicate-screen behavior. PRD §4.4 and SRS FR-075 now record the correction.
- **User direction (2026-11-26):** Keep Focus tools as the Settings page and move Long video out of Purposeful Launch into a direct Focus tools entry. PRD §4.4 and SRS FR-076 record the route split.
- **User direction (2026-11-26):** Remove Purposeful Launch from the UI because Creator Shelf and Hashtag Shelf are already direct Focus tools. The active Instagram shortcuts remain the standalone shelves; FR-075 is deferred.

## Goals

- Offer one guided path from Settings → Focus tools → Purposeful launch to Instagram creators or Instagram topics, plus a direct Settings → Focus tools → Long video path for YouTube.
- Reuse the current Creator Shelf and Hashtag Shelf data, validators, openers, and failure handling. Do not make users recreate those entries.
- Let users add, edit, remove, and reopen locally saved YouTube video, channel, or playlist links. Preserve insertion order and reject duplicate destinations.
- Let users enter a one-time YouTube search query without saving the query in Rooko.
- Keep the feature available with tracking consent declined and Rooko Accessibility turned off.
- Keep saved YouTube destination details local and out of analytics, tracking records, and crash diagnostics.

## Non-goals and anti-goals

- Do not filter Instagram recommendations or Reels, hide or block YouTube Shorts, or claim a search results page contains only long-form videos. YouTube controls its results and later browsing; channels and playlists may include Shorts.
- Do not add a sleep schedule, usage limit, subscription, purchase, advertisement, or payment gate.
- Do not require a user to pass through Purposeful Launch before opening either supported app normally.
- Do not change Today or add an onboarding step or a Today shortcut in this first slice.
- Do not fetch video titles, channel metadata, or other destination details from Rooko. Do not add a Rooko network request, permission, or Accessibility dependency.
- Do not log saved handles, tags, URLs, query text, or destination labels.

## Approaches considered

1. **Small category router:** Add a Purposeful Launch row that routes to the existing creator or hashtag shelf, plus a YouTube search action. This is the smallest change and reuses existing UI, but adds an extra navigation step before the user reaches a destination and does not bring the saved choices together.
2. **Purposeful destination flow in Focus Tools (recommended):** Add a focused entry under Focus tools, then choose Creator, Hashtag, or Long video. Show the appropriate existing Instagram entries or locally saved YouTube links; provide add/search and normal-app actions for empty states. This follows PRD §4.4, keeps the main Today screen stable, and reuses existing Instagram behavior. It requires one small local YouTube destination store and URL validation.
3. **Today shortcut to a unified launcher:** Make the picker prominent on Today as well as in Focus Tools. This is quicker to reach but changes the main destination screen before the behavior has evidence of use.

**Implemented direction:** Approach 2, with the user-directed picker/manager separation and direct Long video entry described above. The Today screen remains unchanged.

## Proposed user-visible behavior

### Entry and destination choice

1. Settings → Focus tools lists Purposeful Launch, Creator shelf, Hashtag shelf, and Long video.
2. Purposeful Launch opens a page titled **Start with purpose** with **Creator** and **Hashtag** choices.
3. Creator opens a selection-only picker titled **Choose a creator** with ordered Creator Shelf entries. Selecting one uses the existing Instagram profile handoff and fallback. **Manage creators** or **Add a creator** opens the separate shelf-management screen for save, validation, edit, and remove. An empty picker shows the empty state, **Add a creator**, and **Open Instagram normally**.
4. Hashtag follows the same pattern in a selection-only picker titled **Choose a hashtag**. Selecting one uses the existing Instagram search and manual-search/browser/copy fallback. **Manage hashtags** or **Add a hashtag** opens the separate shelf-management screen. An empty picker shows the empty state and **Open Instagram normally**.
5. Direct Creator Shelf and Hashtag Shelf entries under Focus tools continue to open their management screens. This keeps settings tasks separate from one-item launch selection.
6. The direct **Long video** entry opens the YouTube destination screen. It shows saved destinations in insertion order with add/edit/remove actions, **Search YouTube**, and **Open YouTube normally**. If there are no saved destinations, it offers **Add destination**, **Search YouTube**, and **Open YouTube normally**.
7. When a saved item is selected, Android receives an HTTPS `ACTION_VIEW` handoff explicitly targeted to the corresponding installed app. A true result means Android accepted the handoff; it does not prove the target app displayed the intended screen. If the target app is absent or the handoff fails, offer the same URL in a browser and report when the browser cannot open it.
8. When the user returns, Rooko returns to its existing Today flow. No session object, activity history, count, or launch analytics is created.

### YouTube destinations

- Add accepts HTTPS links from exact YouTube hosts and `youtu.be`, for supported video (`/watch?v=...` or `youtu.be/<id>`), playlist (`/playlist?list=...`), and channel paths (`/@handle`, `/channel/...`, `/c/...`, `/user/...`). A `youtu.be/<id>` link is an accepted link format, not a Shorts route. Reject deceptive hosts, malformed URLs, non-HTTPS links, missing required IDs, and known YouTube `/shorts/...` paths. Do not follow redirects or fetch metadata to validate a destination.
- The user may add an optional display name. If omitted, show a concise generated label from the path type and host; do not fetch a title. Store the normalized HTTPS URL and optional label in a separate private preference list, preserving list order.
- Search accepts non-empty text and opens YouTube search results using a package-targeted HTTPS intent. Do not persist or log the query. Search results can contain Shorts; the Long video launcher does not filter them.
- On destination launch failure or missing YouTube, present the URL and **Open in browser**. If browser handoff also fails, show a clear unavailable message. Search failure offers **Retry**, **Open in browser** using the transient HTTPS search URL, and **Open YouTube normally**. Do not copy, persist, or log the query.

### Persistence and privacy

- Reuse existing Creator Shelf and Hashtag Shelf repositories and storage keys; do not copy their lists into a combined duplicate store.
- Add a distinct local preference key for YouTube destination objects. Validate and normalize before save; reject duplicates; retain insertion order across restart.
- Keep all feature access independent of tracking consent and Accessibility access.
- Add no analytics fields/events, tracking records, crash keys, network requests, or Android permissions. Update the local privacy-policy source to disclose user-saved YouTube destination links and optional names as local app data before release.
- Keep the free feature contract; do not introduce billing or ads.

## Design-system and accessibility constraints

- Use the existing Settings navigation pattern and `AppTypography`, `AppColors`, `AppSpacing`, `AppRadii`, `AppTheme`, `AppIcons`, and `AppIcon` tokens/components.
- Support Light, Dark, and AMOLED themes, 200% system text, TalkBack labels/actions, Android Back, empty/error states, and scrolling on a narrow screen.
- Do not add motion or local color tokens for this feature.

## Acceptance evidence

- Focus Tools opens both Purposeful Launch and Long video directly; the Purposeful Launch categories are Creator and Hashtag, while Long video uses the shared YouTube destination screen.
- Existing Creator Shelf and Hashtag Shelf entries appear in the launcher without copying their data, and launch through their existing handoff/fallback behavior.
- YouTube validation covers accepted watch, `youtu.be`, channel, and playlist links; rejected `/shorts/` routes, malformed links, and deceptive hosts; duplicate rejection; edit/remove/order; and persistence after restart.
- A saved YouTube destination hands off to installed YouTube; an absent app or failed handoff exposes the browser fallback and a clear unavailable state when that fails. A successful handoff is recorded only as an Android handoff, not verified display.
- A one-time search opens YouTube results and is not retained in Rooko preferences or logs. No claim that results are Shorts-free is made.
- The flow works with consent and Accessibility both off; no permission or Rooko network request is added.
- Review light/dark/AMOLED, 200% text, TalkBack semantics, and Android Back. Do not claim device acceptance until observed on a device.

## Builder choices

- Keep the Focus Tools entry as the only Rooko entry point in this slice. A Today shortcut can be considered later with user evidence.
- Use existing Android typed bridge patterns for package-targeted YouTube HTTPS intents and browser fallbacks. Add only the bridge methods needed for the selected flows.
- Keep one-time YouTube queries transient. Only explicitly saved destination links and their optional user-entered display names persist.
- Keep Purposeful Launch free, local, and optional; ordinary app use remains accessible without opening it.

## Builder-check resolutions

- **Short-link wording:** Accept a valid `youtu.be/<id>` video link; reject recognized YouTube `/shorts/<id>` paths. This preserves the documented supported video link while rejecting the known Shorts route.
- **Failed YouTube search:** Offer retry, open the generated HTTPS search URL in a browser, or open YouTube normally. The query remains only in the transient handoff URL and is not stored or logged by Rooko.
