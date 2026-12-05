# Four Focus tool video previews — review

## Creative calls

- Kept the centered phone and Rooko onboarding frame. Creator scrolls the saved list, opens MrBeast's real Instagram profile, and returns. Hashtag opens the saved `#creativework` search and reveals actual Instagram results. YouTube opens the saved channel and then one of its Shorts. The combined clip shows Sleep Routine's schedule, Rook's scheduled pause screen, then the Daily count limit reaching 200/200.
- The scheduled pause is shown before the count limit so the Sleep Routine-only “Cancel tonight” control stays with its own feature. The last count-limit screen says only recognized feeds pause.
- Did not add narration or additional onboarding steps. The clips remain 10.5-second review assets; they are not wired into Flutter onboarding.

## Evidence

- Reviewed the final variant beat sheets and 360 px phone sheets for all four versions, then extracted and inspected representative frames from each encoded MP4. The capture assets show public Instagram and YouTube pages.
- HyperFrames 0.10.1 check: 0 errors; runtime, layout, motion, and craft checks clean; 73/73 contrast checks passed. Strict batch render completed 4/4 clips. FFprobe reports each at 540×1200, 30 fps, 10.5 seconds.
- HyperFrames audio measurement found no audio stream in any clip. These short UI previews are silent; audio was not listened to.

## Review notes

- The smallest text is inside the Instagram hashtag results grid. At phone size, the grid reads as real results but individual captions are not all legible. A later pass could zoom into a result tile while retaining enough of the real Instagram page to show where it came from.
- Kept eight structural lint suggestions about the single-file timeline and nested animated elements. They did not produce runtime, layout, motion, craft, or contrast failures.
