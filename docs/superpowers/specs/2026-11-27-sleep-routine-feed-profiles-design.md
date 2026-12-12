# Sleep Routine Feed Profile Design

## Intent

Sleep Routine needs to recognize whether the foreground Instagram or YouTube screen is a Reels or Shorts feed. The current code gates that behavior on the counter's production detector profile, which also requires item identity and count accuracy. Those are separate capabilities. This change gives Sleep Routine its own exact-version, signed feed-presence profile and validation record.

## Goals

- Resolve a Sleep Routine profile by exact Android package and installed `versionName`.
- Match only bounded, visible, package-qualified resource IDs, using required and excluded marker sets.
- Validate feed recognition independently of per-item counting and identity.
- Keep profiles unsupported unless signed validation data meets the feed-specific gate.
- Preserve schema 1 and 2 registry compatibility and keep existing count profiles unchanged.
- Keep candidate markers out of production resolution until evidence supports them.

## Non-goals

- Do not mark OPPO Instagram `457.0.0.55.73` or YouTube `21.47.483` supported from prior estimator observations.
- Do not activate the existing estimate-only `DebugTextProfiles` for blocking.
- Do not collect feed text, media, screenshots, item identity, count, or observed time for Sleep Routine.
- Do not change the separate in-app Sleep Routine consent or schedule flow.

## Approaches

1. **Reuse the counter profile — rejected.** It preserves one registry path, but leaves Sleep Routine unavailable until item identity and count accuracy pass even though the blocker only needs feed-versus-non-feed recognition.
2. **Use the estimate-only markers directly — rejected.** Existing mappings are broad best-effort rules, not exact-version validated evidence, and could pause ordinary app screens.
3. **Add a separate signed Sleep Routine profile collection — selected.** Registry schema 3 keeps count and feed-presence validation separate, matches full package-qualified resource IDs, and allows catalogued app versions to have independently validated Sleep Routine profiles. Missing, expired, disabled, or malformed profiles fail closed.

## Profile and validation contract

Each signed profile contains a stable profile ID, exact package, exact version name, one to eight required resource IDs, zero to eight excluded resource IDs, and a validation report. Required and excluded IDs must belong to the profile package and may not overlap.

Sleep Routine resource names are limited to 80 characters so every accepted marker can be observed by the scanner. The Android parser requires JSON strings for `profileId`, `versionName`, and validation `reportId`; it does not coerce signed numbers, booleans, or nulls into strings.

A profile is usable only when its registry is signed, unexpired, and has a non-disabled catalog entry for that exact package/version. The feed-specific validation must include at least 200 positive feed cases, 100 non-feed cases, and three device families; precision must be at least 98%, recall at least 90%, and observed false pauses must be zero. These figures are separate from count-profile item-transition evidence.

The current marker mappings in `DebugEventEstimate.kt` are candidate references only. Instagram's current estimate rule uses `root_clips_layout`, `clips_viewer_view_pager`, and `clips_video_container` for major version 456 and later. YouTube's estimate rule uses `reel_recycler` and `reel_player_page_container`. These IDs must be checked against the exact installed versions and tested against Home, Search, profiles, comments, and ordinary YouTube video screens before any profile is signed.

## Acceptance

- Signed schema 1 and 2 payloads continue to parse as before; schema 3 carries `sleepRoutineProfiles` without changing count-profile semantics.
- A Sleep Routine profile resolves only for its exact package/version, a valid schema 3 registry, a non-disabled version entry, and passing feed-validation evidence.
- The matcher returns true only when all required IDs are present and no excluded IDs are present.
- Service scanning supplies complete package-qualified IDs; this avoids the current short-name/full-ID mismatch.
- The Sleep-only event subscription is resolved from Sleep Routine profiles even when no count profile is available. The pause surface is shown only after a complete bounded traversal; reaching the node/fetch cap or receiving a missing child handle makes the scan fail closed.
- No candidate is enabled by this code change. With no validated profile, the Settings UI continues to report unsupported and Sleep Routine remains fail-closed.
- No live target-feed validation is claimed until the user accepts the separate Sleep Routine disclosure and the required device corpus is collected.
