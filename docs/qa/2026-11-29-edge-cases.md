# Rooko edge-case inventory (2026-11-29)

Source: `docs/PRD.md`, `docs/SRS.md`, `progress.md`, and a targeted read of the Kotlin service, Pro billing, Daily count limit, Sleep Routine, and YouTube validator code. This is a review list, not test evidence.

**Update (2026-11-29):** sections 2.1–2.3, 3.7, 4.9, and 9.3 were addressed the same day (see `progress.md`, "Edge-case fixes"). 2.3 was accepted and documented rather than changed in code; 3.7 needed no code change.

Tags:

- **[Gap]** — found in code; behavior looks wrong or risky. Needs a decision or fix.
- **[Open]** — known issue already recorded in `progress.md`.
- **[Unverified]** — required by the SRS but not yet proven on a device.
- **[Spec]** — required edge behavior; listed so it gets a test.

---

## 1. Rooko Pro and billing (FR-079)

1. **[Gap] Lapsed subscription stays active indefinitely.** Entitlement is only re-checked from `MainActivity` (launch/resume/paywall). The Accessibility service reads the cached flag (`ProEntitlementStore.isActive()`). If the subscription ends and the user never opens Rooko, Sleep routine and Daily count limit keep pausing feeds. There is no maximum cache age.
2. **[Gap] Acknowledgment failure is ignored.** `acknowledgePurchase(params) { }` drops the result. A retry only happens on the next refresh. If the user does not reopen Rooko within Play's 3-day window, Play refunds the purchase, while item 1 keeps the cached entitlement active.
3. **[Gap] Intro-price offers display the wrong price.** `ProPlanMapper.toPlan` shows only the last paid phase and recognizes a trial only when the first phase is free. A discounted (non-zero) intro phase is hidden, so the paywall shows the regular price while Play charges the intro price first.
4. **[Gap] Billing connection callbacks can hang.** If `onBillingServiceDisconnected` fires before `onBillingSetupFinished`, `pendingWhenReady` callbacks are never invoked, so the Flutter `getSnapshot` result never returns. Confirm with `enableAutoServiceReconnection()` behavior.
5. **[Spec]** Pending purchase (cash/slow card) shows pending and does not unlock; it completes while Rooko is closed and unlocks on next refresh.
6. **[Spec]** User cancels the Play sheet: return to paywall with no error.
7. **[Spec]** `ITEM_ALREADY_OWNED` (reinstall, second device, same account): refresh and unlock.
8. **[Spec]** Different Google account on the device (no Pro): refresh returns no purchases, so Pro turns off.
9. **[Spec]** Grace period (still PURCHASED) vs account hold (not returned): Pro stays on in grace, turns off on hold.
10. **[Spec]** Refund or revoke from Play Console: Pro turns off on next refresh.
11. **[Spec]** Play Store missing/outdated, billing unavailable, or offline on first launch: plans unavailable, Continue disabled, Try again works, cached result kept.
12. **[Spec]** Pro lapses while a Sleep/limit pause is showing: overlay should drop on the next refresh; saved schedule, limit, and consent are kept and resume when Pro returns.
13. **[Spec]** Pro lapses with the limit sheet open: Unblock for today, edits, and consent still save correctly.
14. **[Spec]** Debug `rooko_debug_pro` extra: `active`, `inactive`, `clear`, and an unknown value (treated as clear). Must be ignored in release.
15. **[Spec]** Only one base plan returned (e.g. monthly not configured in a region): paywall shows one card and selects it.
16. **[Spec]** No purchase token, order ID, or account ID in logs, Analytics, Crashlytics, or backup.

## 2. Daily count limit (FR-078)

1. **[Gap] Corrupt limit value wipes consent.** In `DailyCountLimitStore.load()`, an out-of-range or non-step `limit` (e.g. 105) makes the config constructor throw. The whole state then defaults, so consent and the unblocked date are lost too. Failing closed is right; dropping consent may not be.
2. **[Gap] Travel west after unblocking re-pauses.** The unblocked date is compared by local date. Example: unblock at 00:30 on the 30th, then fly to a zone where it is still the 29th. The pause returns.
3. **[Gap] Clock or timezone change bypasses the limit.** Moving the device date forward starts a new day with a zero count. Moving it back applies that date's count. No guard exists (none is specified either). Decide if this is acceptable.
4. **[Spec]** Total exactly equals the limit: pause (`>=`).
5. **[Spec]** Limit-reaching count accepted while the user is in the feed: pause appears immediately, not only on the next feed entry.
6. **[Spec]** Limit edited below today's total: next recognized feed pauses. Edited above: current pause lifts.
7. **[Spec]** Turned off while paused: pause lifts.
8. **[Spec]** Unblock for today, then midnight passes while the user is in the feed: pause returns at 00:00.
9. **[Spec]** Midnight reset while paused: pause lifts because the new day's total is 0.
10. **[Spec]** DST transition day (23- or 25-hour day): reset follows local midnight.
11. **[Spec]** One app has recognition, the other is unavailable: pause only where available; sheet must not claim both apps are protected.
12. **[Spec]** Tracking consent withdrawn, Accessibility off, overlay attach fails, incomplete scan: show Unavailable, never Paused.
13. **[Spec]** Sleep Routine and limit both apply: surface names both reasons; Return to Rooko opens the right sheet.
14. **[Spec]** Return to Rooko removes the overlay, so the sheet must not say a feed is currently paused.
15. **[Spec]** Estimated counts overshoot or miss: pause comes slightly early or late (disclosed).
16. **[Spec]** Non-feed screens (comments sheet, comment tray, search, profiles, DMs, long videos, Instagram Home) never pause.
17. **[Spec]** Selected apps changed to remove one app: no pause in the removed app.
18. **[Spec]** Legacy daily-limit preferences exist from older builds: never read or applied.
19. **[Open]** YouTube picture-in-picture can keep a Short playing after the feed is paused (applies to both pauses).
20. **[Unverified]** Live Reels/Shorts pause, non-feed exclusions, themes, large text, TalkBack (user skipped the walkthrough).

## 3. Sleep Routine (FR-077)

1. **[Spec]** Overnight window (e.g. 23:00–07:00): occurrence belongs to the start date; Cancel tonight after midnight cancels the started occurrence only.
2. **[Spec]** Window start falls in a DST gap: starts at the transition. End in a DST overlap: uses the later offset.
3. **[Spec]** Start equals end: rejected by the editor.
4. **[Spec]** No weekdays selected, or no target apps: cannot activate; no preview.
5. **[Spec]** Overnight window whose start weekday is selected but the next day is not: the window still ends the next morning.
6. **[Spec]** Back-to-back windows (yesterday's overnight end overlaps today's start): correct window and countdown chosen.
7. **[Spec]** Device sleeps across a boundary: boundary timer uses `postDelayed` (uptime, pauses in deep sleep). Screen-on and time-change broadcasts force a refresh. Check a window start while the screen is on but idle.
8. **[Spec]** Manual time change, date change, timezone change: boundary recomputed.
9. **[Spec]** Screen off: overlay hides; screen on: rechecked after a delay.
10. **[Spec]** Disclosure v1 accepted only (before estimated profiles): must re-consent for v2.
11. **[Spec]** Incomplete bounded scan (node or child-fetch limit, child fetch fails, 81-character resource name): no pause, report unavailable.
12. **[Spec]** Leaving the target app during a pause: overlay removed; package names not saved or logged.
13. **[Spec]** Re-enabling the routine clears old canceled nights.
14. **[Unverified]** TalkBack, reduced motion, overlay failure, service loss, boundary enforcement, and cancellation on device.

## 4. Counting and detection (FR-010 to FR-021)

1. **[Spec]** Item visible under 1,000 ms (fast swipe): not counted.
2. **[Spec]** Stationary item with repeated content-change events: at most one count.
3. **[Spec]** Same item revisited within 5 minutes: no second count; after 5 minutes it may count once.
4. **[Spec]** Reconnect while a feed is already visible: seed a baseline, do not count the visible item.
5. **[Spec]** Return from Rooko to the feed: keep recent item identity, no recount.
6. **[Spec]** Ads, live streams, long videos, comments, search, Home feed: no count.
7. **[Spec]** Two items with comparable on-screen area (mid-transition): no identity, no count.
8. **[Spec]** Labels that are only counts, digits, relative ages, or control words: dropped from identity. Two different Reels with identical stable labels may collide (missed count).
9. **[Spec]** Target app updates while the service runs: version is read live, but check that cached feed recognition does not survive the update.
10. **[Spec]** Unknown or catalog-only version with no estimated signals: fail closed, no count.
11. **[Spec]** Instagram 456+ missing any of the three required markers: no estimate.
12. **[Spec]** Detector crashes repeatedly or exceeds its false-positive threshold: profile fails closed; local data stays readable.
13. **[Spec]** Wall-clock change during dwell: dwell uses monotonic time.
14. **[Spec]** Process killed right after an accepted event: event and aggregate agree after restart.
15. **[Spec]** Replay of the same event ID: idempotent.
16. **[Open]** Scan backlog during rapid swipes dropped most pending item scans (10 Reels viewed, few counted).
17. **[Open]** Duplicate estimates and missed Shorts remain known limitations; the accuracy gate is not met.

## 5. Detector registry (FR-018)

1. **[Spec]** Offline with a valid unexpired cache: use the cache.
2. **[Spec]** Offline with an expired cache: fail closed.
3. **[Spec]** Invalid signature, malformed payload, unknown field, text selector, regex, or out-of-bound list: reject; keep the prior valid cache.
4. **[Spec]** Sequence rollback: reject.
5. **[Spec]** Device clock wrong (far future or past): expiry checks may wrongly accept or reject.
6. **[Spec]** v1 payload referencing a non-bundled profile: reject.
7. **[Open]** Production profile map is empty; host is not project-controlled; registry expiry date must be renewed before it lapses.

## 6. Days, time, and Progress (FR-016, FR-034, FR-035, FR-055)

1. **[Spec]** Event at 23:59:59.9 vs 00:00:00: correct local date.
2. **[Spec]** Timezone change mid-day: past events keep their date; day becomes unverified.
3. **[Spec]** DST offset change in the same zone: day stays verifiable.
4. **[Spec]** Saved zero day with full coverage shows 0; partial or unknown coverage shows unknown; a missing day shows the empty state.
5. **[Spec]** Week total zero but one day unverified: total shows unknown.
6. **[Spec]** Week-over-week difference only with 14 verified days; otherwise "—".
7. **[Spec]** Weekly time sum only when all seven durations exist.
8. **[Spec]** Legacy rows without hourly buckets: placeholder chart, total kept. Without duration: "—".
9. **[Spec]** Exact event times older than 7 days: never inferred.
10. **[Spec]** Initial hour: latest counted hour; zero Today selects the current hour; earlier zero day selects noon.
11. **[Spec]** First verified day is only a baseline; an equal count does not earn Victorious; only strictly lower.
12. **[Spec]** Fast date/view switching: stale responses ignored. Refresh failure on resume keeps old data.
13. **[Spec]** Observed time: gaps over 5 s, screen off, Rooko foregrounded, feed exit, service death, consent loss, selection or version change: not credited.
14. **[Spec]** Selected apps changed mid-day: day verification invalidated.
15. **[Spec]** Room migrations v1 to v6: no double import on repeated launch; totals, coverage, and corrections preserved.

## 7. Today, Rook, and floating counter (FR-031, FR-050, FR-051, FR-056 to FR-059)

1. **[Spec]** Count band boundaries: 49/50, 99/100, 149/150, 199/200.
2. **[Spec]** Sleeping when consent, monitoring, or every counting path is unavailable; overlay loss alone does not change the pose.
3. **[Spec]** Recovering only for up to 600 ms after a validated feed exit, once.
4. **[Spec]** Rive load failure, reduced motion, or backgrounding: matching SVG.
5. **[Spec]** Permission wall shown; X dismisses to a banner; top navigation hidden under the wall.
6. **[Spec]** Floating counter: transient missing root holds at most 1,500 ms; repeated gaps do not extend it; comments hide immediately.
7. **[Spec]** Midnight with the counter visible: refresh only after re-resolving version and feed. Midnight with it hidden: stays hidden.
8. **[Spec]** Overlay permission revoked while the counter shows: hide within 5 s.
9. **[Spec]** Counter dragged off-screen or near a notch; device rotation; split-screen.
10. **[Open]** Floating counter disappearance near 53 Reels: fix landed, long-session retest pending.

## 8. Onboarding (FR-001, FR-002, FR-002A, FR-002B, FR-002C)

1. **[Spec]** Process death on any question or story page: page and answers restored.
2. **[Spec]** Question 4 "I'm still finding it": skips 5–7; Back from 8 returns to 4.
3. **[Spec]** Rapid repeated taps during a fade handoff: ignored.
4. **[Spec]** Backgrounding mid-animation: paused, resumes correctly.
5. **[Spec]** "1,000+" answer uses 1,000 as the projection input.
6. **[Spec]** Decline tracking consent: usable without counting; route back to consent later.
7. **[Spec]** Return from Accessibility Settings without granting: actual state queried, not assumed.
8. **[Spec]** Neither Instagram nor YouTube installed: no default selection; final handoff offers only Today.
9. **[Spec]** Final handoff opens a selected app: welcome sheet stays pending for the next Rooko view.
10. **[Spec]** Drafts cleared on completion; existing users never see the welcome sheet.

## 9. Shelves (FR-073, FR-074, FR-076)

1. **[Spec]** Creator: `@@name`, uppercase, 31 characters, reserved routes (`explore`, `reels`, …), lookalike hosts (`instagram.com.evil.com`), duplicates after normalization.
2. **[Spec]** Hashtag: Unicode tags, 100 vs 101 code points, emoji, `##tag`, wrong path on the right host.
3. **[Gap] YouTube links users commonly paste are rejected.** `YoutubeDestinationUrlValidator` rejects any fragment (`#t=30`), `http://`, `/live/<id>`, `/embed/<id>`, and `music.youtube.com`. `watch?v=…&list=…` silently drops the playlist. Decide whether to accept or explain these.
4. **[Spec]** YouTube search: blank, whitespace-only, control characters, 200 vs 201 code points; query never saved or logged.
5. **[Spec]** Target app missing or disabled; browser missing: fallback actions and an error message.
6. **[Open]** Instagram opens tag links on "For you", not the Tags results.

## 10. Permissions, lifecycle, and system

1. **[Spec]** Accessibility revoked mid-session: detection stops, coverage gap starts, verification invalidated.
2. **[Spec]** OEM battery killer stops the service (OPPO, Realme): reported as a possible coverage gap.
3. **[Spec]** Debug reinstall or `flutter run` disconnect turns Accessibility off (seen on OPPO).
4. **[Spec]** Firebase init failure: app still works.
5. **[Spec]** Backup or device transfer: Pro, limit, and Sleep stores excluded.
6. **[Spec]** Help & Feedback: no email app installed; clipboard copy shows the exact preview first.
7. **[Spec]** Theme switch while sheets are open; 200% font scale; TalkBack order on every sheet.

## 11. Release blockers touching edge cases

- Public Privacy Policy on Google Sites not republished with current behavior.
- Detector accuracy gate (200 transitions, 100 stationary cases, 3 device families) not met for any version.
- Export and Delete local data (FR-036, FR-037) not implemented.
