# Video 13 — contextual first-run guidance

26 December 2026. @GUHMP4, f8ff23ddffe14ec280f7cb86d39b274a.mp4, 57.67 s, SHA-256 `284ba598fa22f45556b4c1be088a2f7b37ea8b22c7af3223b29d33f821eb0dd2`. Visual/caption sampling, audio not transcribed; historical duplicate status unverified.

- 00:00–00:13: retention issue (creator anecdote; no expected VEKAID retention uplift).
- 00:20–00:29: avoid mandatory slide teaching; contextual instruction beside actual controls.
- 00:34–00:40: alternatives shown, including Apple TipKit and React Native libraries. VEKAID is native SwiftUI, minimum iOS 16: use a small native inline equivalent rather than add SDKs or require iOS 17.
- 00:40–00:46: short, natural sequence, show only when actual content is available. Reference: https://developer.apple.com/design/human-interface-guidelines/onboarding

## Changes
Keep onboarding identity, guest/sign-in choices, goal routing, asset pages, localization, and accessibility. Collapse optional value carousel on welcome; existing Profile > Explore VEKAID still shows the original pages. After direct Home entry, offer one inline hint at a time: actual Missions button, then real Academy button upon return from Work (or after successful Home mission creation). Choosing Academy directly completes the tour; other paths are not blocked. Do not start a tour automatically for existing users or those explicitly selecting a goal. Hints wait for Home, loaded accessible mission storage, and no pushed Home command. No forced screen, overlay, dummy target, or timer. Skip ends all hints; deliberately replay via Profile. State stored on device, as existing onboarding preference; no tracking or network. Sixteen localized rows, using existing translated Skip. No extra cost, no dependencies.

## Evidence required before merge
Unit cases cover order, no reactivation after finishing, and 16 locale copy. New UI journey covers actual Work route, returning to Home, skipping and explicitly replaying. On final candidate also verify clean guest, direct goal, sign-in, existing installation (no guide), completed/skip persistence on relaunch, Academy direct navigation, no hint during load/storage failure, Arabic RTL, Dynamic Type and VoiceOver, compact width, Reduce Motion, and previous carousel/guide access. Verify scroll and focus on real devices, including visual spacing. Linux context has no Swift/Xcode; native tests not run here. No claim of retention improvement or release readiness.
