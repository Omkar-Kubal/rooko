# Rooko Google Play phone screenshots

Upload the eight numbered PNGs in order. They are English, opaque 1080 × 1920 phone assets with one short headline and actual Flutter UI on each image. The first three show controlled, internally consistent **illustrative data** (Today 34 = Instagram 19 + YouTube 15; Day buckets sum to 34; Week bars sum to 337). The capture harness does not access a device, modify user records, or ship in the app.

`manifest.json` supplies the upload order and alt text (all under 140 characters). The preview in image 04 is Rooko's first-launch simulated counter preview and keeps its visible **PREVIEW** marker.

Regenerate from the repository root with `powershell -NoProfile -ExecutionPolicy Bypass -File tool/store_screenshots/run.ps1`. The script runs the Flutter capture tests, encodes opaque RGB PNGs, and checks the image count, dimensions, format, size, and alt text. Before Play upload, review screenshots and release behavior together; in particular, release detector support and permission behavior remain subject to the project's acceptance gates.

Google's current phone limit is eight images. Its asset guidance recommends at least four 1080 × 1920 portrait images for screenshot-led recommendation placements and asks that the first three show actual app UI prominently: https://support.google.com/googleplay/android-developer/answer/9866151
