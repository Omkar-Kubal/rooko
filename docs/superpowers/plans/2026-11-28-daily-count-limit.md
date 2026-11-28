# Daily Count Limit Plan

**Status (2026-11-28):** Code implemented in the uncommitted `main` checkout (PRD §4.4 flow 5, PR-04/05, SRS FR-078). Unit/widget suites and debug build passed. The user skipped the live OPPO feed walkthrough; device pause behavior remains unverified. See [QA evidence](../../qa/2026-11-28-daily-count-limit-implementation.md).

**Goal:** The user sets one combined daily limit for counted Reels and Shorts. When today's total reaches it, Rooko pauses recognized Reels and Shorts feeds in both selected apps. Unblock for today, inside Rooko, lifts the pause until local midnight.

**History:** On 2026-11-28 an earlier plan read PRD §4.4's "Whole-app limit" as a foreground-time limit that blocks the whole app. The user corrected this: the intended limit is count-based. That plan, its measurement spike code, and its doc edits were removed before any commit.

## User decisions (2026-11-28)

- **Trigger:** the combined Reels and Shorts count across both selected apps reaches the limit. This is the same total Today shows, including estimated counts.
- **Block scope:** only recognized Reels and Shorts feeds. Messages, search, profiles, and long videos stay usable.
- **Apps:** both selected apps pause together.
- **Unblock:** Unblock for today, inside Rooko, lifts the pause in both apps until local midnight. The limit applies again the next day.

## Defaults chosen in this plan (change if you disagree)

- **Limit:** 10–500 in steps of 10, suggested 100. One limit for every day, no weekday schedule.
- **Pause timing:** "reaches" means total ≥ limit. The feed open when the limit-reaching count is accepted pauses at once.
- **Pause surface:** the Sleep Routine layout with Rook in today's count pose and only Return to Rooko. There is no unblock on the pause surface; Return to Rooko opens the Daily count limit sheet, where Unblock for today sits with a short confirmation.
- **Consent:** a separate disclosure, following the Play policy for each Accessibility purpose. The tool requires tracking consent, because it needs counts.
- **Edits:** apply immediately; turning the limit off lifts the pause.
- **Today, Progress, floating counter:** unchanged.

## Source classification

| Input | Class |
|---|---|
| Count-based limit, feeds only, both apps, Unblock for today in Rooko | User-approved Rooko requirement |
| Range, pause timing, surface actions, consent shape, edit timing | Proposal accepted as plan defaults |
| SocialLite blocker and limit code paths | REA observation only; not a requirement |

## Architecture

- **Kotlin model:** `DailyCountLimitConfig(enabled, limit, schemaVersion)` and `DailyCountLimitStore`. The store uses private preferences `rooko_daily_count_limit.xml`, excluded in `data_extraction_rules.xml` and `full_backup_rules.xml`. It holds the config, consent, and `unblockedDate`; corrupt data turns the feature off.
- **Evaluator and status:** keep the pure count decision separate from runtime availability. Evaluate the configured limit against a loaded persisted total for the current local date and selected-app set; an absent or failed total load is `Unavailable`, never zero. Compose that decision with tracking and limit consent, Accessibility operation, selected installed app versions, per-app recognition availability, root-scan result, and overlay attachment when reporting whether a pause is available or actually shown. `Reached` means the threshold is met, not that a feed is currently paused. The sheet shows "Limit reached" at the threshold; it does not say "Feeds paused" because opening Rooko removes the feed overlay. Resolve recognition per selected app: an unavailable app fails closed and is named as unavailable, while another selected app with working recognition can still pause. Never describe partial availability as protection in both apps.
- **Combined total:** use the same persisted combined count and selected-app scope as Today, including estimated accepted events. `FloatingCounterTotalCache` is a useful service cache, but starts unloaded and its Room load currently returns without data when `countStore` is absent. Make the limit's total available independently of the floating-counter toggle, load it from the read-only repository after service start, and keep pause evaluation unavailable until that load succeeds. Invalidate or reload on local-day or selected-app changes, tracking-consent changes, process restart, and failed or stale loads. Update only after an event has persisted, then immediately reconcile the active recognized feed. Never treat the cache's initial zero as an authoritative total.
- **Service:**
  - Extract feed recognition from `observeSleepRoutineFeed`: it currently returns before scanning whenever Sleep consent or schedule is off. Resolve the same validated-or-estimated profile for each independently eligible selected app, but authorize the limit with its own disclosure and tracking consent. Sleep consent must not be required for the limit, and limit consent must not activate Sleep. Subscribe to the union of eligible target packages; inspect only selected target roots and fail closed on an incomplete or unavailable scan.
  - Reconcile both reasons after a persisted count, feed/window change, service start, configuration or consent change, unblock, time/date/timezone change, and local-day rollover. A threshold reached while the selected feed is already open must trigger a fresh recognition check and pause without waiting for another swipe or window event. Remove or update the surface on feed exit, unblock, limit off, an edit above the total, midnight, or service loss; do not remove a still-active Sleep pause when the limit alone changes.
- **Pause surface:** generalize `SleepRoutinePauseOverlay` into one service-owned surface whose reason list and actions update without adding duplicate windows. Limit-only shows its count pose and Return to Rooko; Sleep-only keeps its approved Rook, countdown, and Cancel tonight. With both reasons active, keep Sleep's approved Rook and countdown, name both reasons, offer Return to Rooko and Sleep's Cancel tonight, and keep the count-limit reason visible if Sleep is canceled. Unblocking the limit leaves a still-active Sleep pause. Use the approved transparent static count-pose PNGs via native drawable resources and `RookCountPose.fromCount`; only Sleep uses its bubble motion. Preserve system Back/Home behavior and Sleep regressions.
- **Bridge and route:** `com.heykakaa.rooko/daily_count_limit_v1` with `getSnapshot` (config, consent, authoritative today's total or unavailable, per-app recognition availability, and current state), `saveConfig`, `setEnabled`, `setDisclosureConsent`, and `unblockForToday`. Validate bounds and consent natively. Return to Rooko passes a one-shot launch extra; handle both cold launch and `onNewIntent`, deliver the pending destination after Flutter is ready, and open Settings → Focus tools → Daily count limit. Consume it once, preserve normal onboarding/Back behavior, and show a recoverable error if the Activity cannot open.
- **Flutter:** `daily_count_limit_screen.dart`, opened from `focus_tools_screen.dart` through the existing sheet helper. It has a limit stepper, a status line ("23 left today", "Limit reached", "Unblocked for today", "Unavailable: <reason>"), Unblock for today with confirmation, and the consent flow. Use tokens, `AppIcons`, Light/Dark/AMOLED, TalkBack, and 200% text.

## Tasks

1. **Model, evaluator, and store with unit tests:** below/at/above the limit, unloaded/failed total, unblocked date, midnight, DST and timezone change, raising and lowering edits, corruption, consent decline/revoke, and saved legacy values remaining inert.
2. **Shared pause surface refactor:** package the five approved native count poses; keep Sleep regression tests green; add limit-only and both-reasons action/reconciliation tests, including canceling Sleep while the limit remains and unblocking the limit while Sleep remains.
3. **Service integration with tests:**
   - pause on the limit-reaching count while in a feed;
   - pause on later feed entry in both apps;
   - no pause on non-feed screens;
   - unblock and edit lift the pause;
   - recognition works with Sleep Routine off and separate limit consent, and neither purpose consent activates the other;
   - service restart with an unloaded total, stale or failed Room load, selected-app changes, timezone/day rollover, and a persisted count while the cache is loading;
   - Unavailable when consent, access, total, or recognition is missing; overlay attachment failure and recovery.
4. **Bridge and Flutter sheet:** widget tests for setup, consent decline, threshold reached versus a pause actually shown, unblocked, per-app Unavailable, and one-shot cold/warm Return routing with Back and normal onboarding.
5. **Verification:**
   - Flutter tests and analyzer; Android unit tests; a debug build installed with `tool/dev/Install-RookoDebug.ps1`.
   - OPPO walkthrough with a temporary low limit (with the user's OK): reach it in Reels, enter Shorts while still reached, reopen, Unblock for today, edit up and down, and turn Accessibility off. Verify non-feed Instagram/YouTube screens, Sleep-only and both-reason behavior, Back/Home, service restart, theme, large text, TalkBack, and reduced motion. Restore the prior limit and consent state after the check.
   - Record the evidence in `docs/qa/`.
   - Before release, republish the updated public privacy policy, update the Play Accessibility declaration for this purpose, and review the actual pause behavior against current Play Accessibility and Device and Network Abuse policy. A clean build and separate consent do not establish Play approval.

## Risks

- **Estimated counts:** the pause can come slightly early or late. The disclosure says so.
- **YouTube picture-in-picture:** can keep a Short playing outside the paused feed, the same open gap as Sleep Routine.
- **Recognition:** where no validated or estimated recognition exists for an installed version, the limit reports Unavailable for that app.
