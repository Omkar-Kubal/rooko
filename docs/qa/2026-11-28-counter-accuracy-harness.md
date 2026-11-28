# Counter accuracy harness — Phase 0 + 1 (2026-11-28)

Device: OPPO CPH2565, Android 15, debug Rooko `1.0.0`. Targets: Instagram `457.0.0.55.73`, YouTube `21.47.483`. Tool: `tool/counter_harness/Invoke-CounterHarness.ps1` (adb swipes; content-free estimator summary; optional label-shape rows). Raw reports stayed under git-ignored `tmp/counter-harness/`; no labels, hashes, item IDs, timestamps, or screen captures were collected. The agent opened Instagram/YouTube with the user's permission and read only Rooko's category files and on-device-filtered resource-ID names.

## Method and limits

- Ground truth assumes each adb forward swipe advances exactly one item. No screen recording audited that assumption, so ad items, failed swipes, or app auto-advance can be miscounted as detector misses or extras.
- One device, one version per app, 20–30 swipes per run. This is engineering evidence, not the SRS accuracy gate (≥200 transitions, ≥100 stationary/non-feed cases, ≥3 device families).
- The first harness run already included the Phase 1 label filter and dominant-node selection; the pre-change code was not measured on these versions.
- The label-shape probe adds a bounded root walk per scan on the single item-scan worker and measurably lowered recall (Instagram 76.7% probe-on vs. 93.3% probe-off). It is now opt-in (`-LabelShapes`) for anchor discovery only.

## Results

| Build | App | Probe | Forward counted | Overcount | Hold counted | Revisits counted |
| --- | --- | --- | --- | --- | --- | --- |
| Filter + dominant node | Instagram | on | 16/20 (80%) | 0 | 0 (8 s) | 0/3 |
| Filter + dominant node | YouTube | on | 19/20 (95%) | 0 | 0 (8 s) | 1/3 |
| + Instagram anchors, digit masking | YouTube | on | 27/30 (90%) | 0 | 0 (8 s) | 1/3 |
| + Instagram anchors, digit masking | Instagram | on | 23/30 (76.7%) | 0 | 0 (8 s) | 0/3 |
| + Instagram anchors, digit masking | Instagram | off | 28/30 (93.3%) | 0 | 1 (8 s) | 0/3 |
| + Instagram anchors, digit masking | YouTube | off | 28/30 (93.3%) | 0 | 0 (8 s) | 1/3 |
| + Instagram anchors, digit masking | Instagram | off | 5/5 | 0 | 0 (30 s) | — |

## Findings

- Instagram 457: before anchors, 13 scans had only control-word item labels (caption component without a caption) and 14 had no key. Label-shape rows showed `clips_author_username` (text/description) and the `clips_media_component` description changing about once per transition while remaining stable within an item; these are now read before caption labels. After that, missing/all-volatile keys fell to 2–3 per 30 swipes.
- YouTube 21.47: Shorts page labels expose no resource IDs, so resource-ID anchors are unavailable. The filter removes leading control labels; digit masking stops counts inside longer descriptions from splitting an item. One of three back-swipe revisits counted in every run; whether that is a forward miss recovered on revisit or an unstable identity is unresolved without a recording. Eight sponsored scans in one run were skipped by design.
- The Instagram 8-second hold counted once in one run and not in the 30-second hold; cause unresolved.

## Next

- Audit one run per app with `-Record` to separate ads, failed swipes, and true misses.
- Investigate unconfirmed candidates (Instagram 38 candidates → 29 counts + 2 duplicates) and the YouTube revisit recount.
- Make the label-shape walk cheaper or sample it, then extend runs toward the SRS gate on more devices.
