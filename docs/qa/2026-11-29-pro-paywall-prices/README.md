# Rooko Pro paywall prices on device (2026-11-29)

OPPO CPH2565, Android 15, Dark appearance, debug build.

Google Play cannot return real plans yet: the products are not created in Play Console, and a sideloaded debug build is not on a Play testing track. To check the layout, a temporary local build replaced the billing service with a fixed catalog using the approved India prices (Yearly ₹299 with a 7-day trial offer, Monthly ₹49, Lifetime ₹599). That QA code was removed and never committed, and the normal build was reinstalled.

- `01-yearly-trial-default.png`: Yearly selected by default, "7-day free trial, then billed every year", SAVE 49% badge, Start free trial.
- `02-all-plans.png`: Yearly ₹299.00, Monthly ₹49.00 (no trial), Lifetime ₹599.00 last.
- `03-lifetime-selected.png`: Lifetime selected; button reads "Unlock for ₹599.00", with one-time purchase copy.

Still unverified: real Play prices and the trial offer from Play Console, USD prices outside India, and purchases. These need the products created and a build installed from a Play internal testing track with a license tester account.
