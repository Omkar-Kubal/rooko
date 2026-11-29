# Rooko Pro pricing (2026-11-29)

User-approved launch prices for Rooko Pro (PRD section 6, SRS FR-079). Prices are set in Play Console; the app shows only what Google Play returns.

| Plan | Play product | India (tax-inclusive) | Outside India (USD base) |
| --- | --- | --- | --- |
| Monthly | `rooko_pro` base plan `monthly` | ₹49 | $2.99 |
| Yearly | `rooko_pro` base plan `yearly`, 7-day free-trial offer | ₹299 | $14.99 |
| Lifetime | `rooko_pro_lifetime` (non-consumable) | ₹599 | $34.99 |

## First-release offer plan (user-approved 2026-11-29)

Launch with three things only:

1. The approved prices above.
2. A 7-day free trial on Yearly only, with Yearly selected by default and Lifetime shown last. The app enforces this: it ignores trial offers on Monthly and Lifetime (`shouldUseProOffer` in `lib/core/pro/pro_products.dart`), and the paywall orders plans Yearly, Monthly, Lifetime.
3. Grace period and account hold turned on for `rooko_pro` in Play Console, so failed UPI renewals are retried. The app needs no change: it stays unlocked while Play reports the purchase in grace, locks during account hold, and unlocks on the next reconcile after recovery.

Run four to six weeks, then read Play Console: trial starts, trial-to-paid conversion, plan mix (yearly, monthly, lifetime), and recovered renewals. Add one next offer only:

- Lifetime is most of the sales: raise it toward ₹899 / $44.99.
- Few trial starts: test a low first month (₹19 / $0.99).
- Lapsed subscribers exist: add a win-back offer.

Deferred: monthly-to-yearly upgrade offers, cancellation save offers, seasonal promotions, and India prepaid plans. Never use countdowns, counts, Rook state, or health answers as pressure.

## Setup rules

- Set India by hand. Play's auto-conversion of $14.99 is roughly ₹1,250, three to four times local competitors.
- For other price-sensitive markets (for example Indonesia, Brazil, Pakistan), lower Play's suggested local prices by purchasing power, using India as the reference. Other countries use Play's localized prices from the USD base.
- Offer the free trial only on the yearly plan. Monthly and lifetime have no trial.
- Estimated proceeds: India ₹299 yearly is about ₹215 after 18% GST and the 15% subscription fee; $14.99 is about $12.70 before any local sales tax. Confirm current Play fees before release.
- Review after four to six weeks using trial starts, trial-to-paid conversion, and plan mix.

## Evidence

Global competitors (USD): Opal $99.99/yr, $19.99/mo, $399 lifetime, widely called expensive; Freedom $39.99/yr, $8.99/mo, lifetime about $99–199; BePresent about $59.99/yr; one sec $19.99/yr, $2.99/mo, $99.99 lifetime; AppBlock $4.99/mo, $29.99/yr; ShortBlocker $1.99/mo, $12.99/yr; ScreenZen free with optional tips. RevenueCat 2026: health and fitness pricing clusters near $39.94/yr and $9.99/mo; the median annual price across apps is about $34.80; 5–9-day trials convert best in health and fitness.

India: blockit ₹99/mo, ₹399/yr; Regain ₹199/mo, ₹499/yr; AppBlock about ₹119/mo; Duolingo Super from about ₹89/mo. Purchasing-power guidance places a $19.99 product near ₹650–700. Payment write-ups report a preference for one-time purchases and declining UPI AutoPay renewal success, which supports a lifetime plan.

Brainrot-style competitors (reel counters with a brain mascot):
- BrainPal (EpowerX Labs, `com.brainrot.android`, about 1.9 million Play downloads, the closest match): counter, brain view, and friend battles are free; BrainPal Plus adds a daily reel limit that blocks Reels and Shorts, at ₹99/mo or ₹999/yr. Its refund policy says the yearly price is ₹199–999 depending on offers.
- Brainrot: Screen Time Control (Smolworks, iOS): $3.99/mo, yearly $9.99–49.99; a 2026 listing shows $49.99/yr and $12.99/mo. Users ask for a one-time option.
- Brainrot: Focus & Screen Time (iOS): $9.99/mo, $59.99/yr. brainrot: screen time + focus (iOS): $8.99/mo, $49.99/yr. SmartScroll (iOS): $24.99–49.99/yr.
- BrainRot: Reels Scroll Counter, Brainrot - Stop Wasting Time, and Brain Detox (Android) are free with premium tiers; rupee prices were not found.

Rooko's prices undercut BrainPal's list prices in India (₹49 vs ₹99 monthly, ₹299 vs ₹999 yearly) and stay close to its deepest offer (₹199). Rooko is also the only one of these with a lifetime plan. Outside India, Rooko is the cheapest brainrot-style option.

Limits: direct Reddit, Quora, and X threads were not found; sentiment comes from aggregators, several of which sell competing apps. Most competitor prices are third-party and must be rechecked in the Play Store from an Indian account.

Sources: [Opal pricing](https://unhookd.app/blog/opal-pricing-is-it-worth-99), [Opal complaints](https://www.fastasarocket.com/alternatives-to/opal-screen-time-app), [one sec store](https://web.one-sec.app/store), [Freedom pricing](https://unhookd.app/blog/freedom-pricing-breakdown-2026), [BePresent pricing](https://usefella.com/bepresent-pricing/), [ScreenZen](https://screenzen.co/), [ShortBlocker](https://play.google.com/store/apps/details?id=com.snorltd.shortblocker), [blockit India](https://apps.apple.com/in/app/blockit-block-shorts-reels/id1492879257), [Regain India](https://apps.apple.com/in/app/regain-study-timer-for-focus/id6756349667), [AppBlock by country](https://appstoreprice.org/en/apps/1515753232), [Duolingo India](https://geopriced.com/price/duolingo-super/india), [RevenueCat 2026](https://www.revenuecat.com/state-of-subscription-apps), [RevenueCat trial length](https://www.revenuecat.com/blog/growth/free-trial-length), [Play regional pricing](https://pricepush.app/blog/google-play-iap-pricing-by-country), [Play fees](https://support.google.com/googleplay/android-developer/answer/112622?hl=en), [India subscription psychology](https://rizevault.razorpay.com/p/the-psychology-of-subscriptions-in), [UPI AutoPay](https://vmobify.com/blog/upi-autopay-app-subscriptions).
