# Immersive recovery — 23 December 2026

Owner feedback: the editorial build lost native depth, motion and continuity. This candidate is an additive UI correction of main `24bc753`, not a rollback of the data model or product routes.

## Recovery
- Reuse the previously implemented dock (before `cdb275a`): moving silver capsule, gesture arbitration, elastic shape, haptics, iOS 26 Liquid Glass with material fallback; keep the later physically separate dock / navigation layout to prevent covering actions.
- Restore the existing low-intensity atmosphere, raised graphite panels, grouped settings and adaptive two-column quick access. Titanium marks actions rather than filling slabs. Replace ambiguous Divider overlays over horizontal rows. Keep original approved photos and typography.
- Unify the app shell in graphite, including Academy; the previous per-tab light scheme was visually inconsistent. Use full-bleed photographic features with scrims, a short image entrance and bounded scroll-driven movement on iOS 17+, without a continuously running animation or remote assets. Respect Reduce Motion, contrast, transparency and large type.
- Preserve all persisted keys, mission mutations, account/authentication, purchase restrictions, localized strings, route identifiers and app variants. No WebView, external library, network service or paid dependency.

## Review checklist — pending actual visual validation
- Home, Work, Academy, Intel and Profile on compact iPhone and larger iPhone: safe areas, titles, photo crops, scroll motion; ensure status area and dock never overlap interactive content.
- Dock tap, drag, cancellation, reselect, keyboard, VoiceOver, RTL; verify content remains reachable and selected icon remains readable.
- Create, import, edit and complete mission; filter and navigate; switch account spaces without data migration.
- Compare default, Reduce Motion, Reduce Transparency, Increase Contrast and accessibility text sizes. No blue CTA slab, vertical row divider or forced light theme switch. Confirm all editorial links remain accessible.
- Local source design gate and five native delivery tests passed; the Linux workspace cannot compile, run or record SwiftUI/iOS. No iPhone IPA or simulator review is claimed; only merge after actual visual review.

## Reference audit (23 December 2026)
Official Apple primary sources verified by reading public documentation/transcripts:
- [Landmarks (SwiftUI sample)](https://developer.apple.com/documentation/swiftui/landmarks-building-an-app-with-liquid-glass): photographic edge-to-edge content, custom glass interactions, native toolbars and adaptive navigation.
- [Meet Liquid Glass](https://developer.apple.com/videos/play/wwdc2025/219/) and [Build a SwiftUI app with the new design](https://developer.apple.com/videos/play/wwdc2025/323/): actual native material, content-first hierarchy and control behavior.
- [Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars), [Motion](https://developer.apple.com/design/human-interface-guidelines/motion), [Layout](https://developer.apple.com/design/human-interface-guidelines/layout): glass belongs on the functional layer, meaningful gesture-responsive animation, safe areas and accessibility. Our dock retains the previously tested separate layout to avoid obscuring interactive elements; scrolling content behind it is not yet demonstrated and is a visual review item.
- [Apple Design Awards](https://developer.apple.com/design/awards/) and [Apple Design Resources](https://developer.apple.com/design/resources/): original app examples and official design kits; not a license to copy third-party UI.
- [Codrops image-to-detail transition](https://tympanus.net/codrops/2022/08/03/large-image-to-content-page-transition/) demonstrates a visual continuity technique; VEKAID uses native SwiftUI image movement instead of Web dependencies. [Motion accessibility](https://motion.dev/docs/react-accessibility) reinforces the distinction between animation and necessary feedback.
- [Mobbin](https://mobbin.com/), [Curated](https://curated.design/), [Details](https://www.details.so/inspo), [Design Spells](https://designspells.com/), [21st.dev](https://21st.dev/) public pages returned descriptions and examples, not exhaustive inspection of all private galleries; Pinterest and Awwwards did not load in this check. No paid access or copied assets, and no claim that every reference in the historical catalog was visually inspected.

Gate: verify the motion in actual recordings, not only still screenshots, before merging or releasing the candidate.
