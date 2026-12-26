# Launch readiness — video 03, 26 December 2026

Source: @GUHMP4, video 17ce0be1453f45288701dfb646d0334e.mp4, 20.77 s. All ten on-screen recommendations are visible by 16 s; audio not assessed. Reuse during stages 1–7; do not make a Figma quota, a paid service or a public release a prerequisite to development. This is a gate, not evidence that every check passed.

| Recommendation | VEKAID decision and release evidence required |
|---|---|
| Apple/Google sign-in | Existing native sign-in and guest path. Verify only providers actually configured, cancellation, account separation, deletion and no loss of guest data. Apple entitlement and commercial distribution require separate authorization; no fake sign-in. |
| Review prompt after value | Defer until there is an actual App Store listing/distribution. Use system StoreKit review request only after completed meaningful work (not only correct answers or positive feedback), noninterrupting, no reward, no repeated prompt or custom rating gate. |
| Paywall after value | Free launch remains free; StoreKit commerce gate stays closed. Before any future offer, verify equivalent real value, prices from StoreKit, optional dismissal and transparent terms. Never block learning on an undefined subscription. |
| Restore purchases | Existing StoreKit restore action. Test with actual configured sandbox purchases before paid release, not with fabricated entitlement. |
| Empty states | Existing mission, workspace, Academy search and certification recovery actions; video 02 guide. Require loading, no data, no search matches, offline, failure and retry for each applicable route. Verify 45-screen inventory at compact width and large text. |
| Crash reporting | Existing native MetricKit counts, local only. Verify subscription on launch; empty batch is not zero crashes. Do not send reports automatically or add a new vendor. |
| Basic analytics | Existing local mission/Academy counters serve real progress. No tracking SDK or identifiers, no new collection of user behavior. Global usage analytics is not active; define purpose, data minimization, consent and deletion before any future telemetry. |
| Feedback/features | Existing support URL and new local draft composer; category, user message, optional app version, explicit system share. Verify empty/oversize validation, cancel/share, and no automatic submission. No central ticket system claimed. |
| Re-engagement | New daily local Academy reminder; defaults off, explicit authorization, chosen time, one repeating identifier, disable and permission-denied path. Validate real notification delivery and cancellation on hardware. No push server or marketing notification. |
| Storytelling screenshots | Use actual simulator/device evidence, capture same theme and locale, crop only non-misleadingly, no invented state, no personal data. Order: Home (what to do today), Work (complete a mission), Academy (question + meaningful progress), Academy summary (review/errors), Intel (current edition with genuine source/timestamp), Profile (privacy/optional reminders). If briefing stale, fix before using a screenshot as store evidence. |

## Seven-stage checks
1. Product: useful freemium journey without sign-in or purchase.
2. References: record this video and Apple documentation; no copied branded screenshots.
3. Information architecture: Home / Work / Academy / Intel / Profile unchanged; reminders discoverable via Profile, feedback via Account > Support.
4. Design and interaction: native SwiftUI, palette A, system controls, localization and accessibility. No fake controls or altered Glass tab bar.
5. Implementation: use native APIs; no paid SDK or new external service.
6. Review: run new tests plus existing recipe for changed routes; verify notification permissions on real iPhone, no delivery without authorization, share cancellation, dynamic type, light/dark contrast, current briefing and nonregression. Use existing captures instead of duplicating tests.
7. Deliver: capture actual screenshot sequence and verify artifact commit and version; perform IPA generation only when owner requests the cumulative release. Do not call this a passed release gate without results.

Apple references:
- https://developer.apple.com/documentation/StoreKit/requesting-app-store-reviews
- https://developer.apple.com/documentation/UserNotifications/scheduling-a-notification-locally-from-your-app
