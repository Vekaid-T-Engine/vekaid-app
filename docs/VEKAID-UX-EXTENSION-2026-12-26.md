# VEKAID — visual extension beyond the original 45 screens
26 Dec 2026 · isolated review branch · no additional spend

The original 45 PNGs are the baseline design contract, not the ceiling. This document extends it to additional destinations, interaction states and accessibility variants. It supplements, never supersedes, VEKAID-45-SCREEN-REVIEW-2026-12-26.md. Do not equate code written, a Figma frame, or a successful build with visual acceptance. No IPA until the owner has reviewed actual candidate captures.

Existing reference library: [mobile interactions](../ios-native/NATIVE-UX-INTERACTION-2026-12-24.md), [Open UI application guide](OPEN-UI-NATIVE-UX-2026-12-25.md). Principles are adapted into original VEKAID design, not copied interfaces. Use the existing native SwiftUI target, bundled assets, access model, 16 languages, reduced motion, accessibility and real data. No paid dependency, no fabricated content or states.

## Additional work and acceptance checks

| Scope beyond original static frames | Current status | Acceptance evidence required |
|---|---|---|
| 1. Academy lesson: paper reading surface, generous spacing, larger question hierarchy | Source implemented | Actual lesson screenshot, Dynamic Type and long question without clipping |
| 2. Academy question feedback: selected answer, distinct correct/incorrect shape and color, animated result, save/failure state | Source revised, existing state logic retained | Record both answer outcomes, persistence, reduce motion and accessible result announcement |
| 3. Career goals and related lessons: light native reading list and progress marker | Source revised | Capture career list, goal detail and lesson route |
| 4. Certification directory: light native list, search and filter, count from the filtered real index | Source revised | Capture unfiltered, filtered, no result and keyboard; validate real result counts |
| 5. Certification revision and roadmap: editorial lists instead of uniform graphite cards | Source revised | Capture actual destinations and verify navigation with long translated labels |
| 6. Intel article: paper reading surface, contrast, line spacing and clear real audio control | Source implemented | Capture long article, simplified dark reading, start/stop real audio if a compatible voice exists |
| 7. Today: a content-led home with prioritised actionable information, photography used as context | Initial candidate, extend/verify | Scroll recording, empty state and no duplicate sections |
| 8. Native dock/navigation: animate selection and route transitions in context, maintain independent tab position | Initial candidate, extend/verify | Video moving through all five tabs, return to prior scroll position, RTL |
| 9. Work: native filters, direct mission actions and reversible change | Initial candidate, extend/verify | Mission creation/edit/completion, undo persistence and cancellation |
| 10. Workspace: real search, source grouping, permission-aware action, empty and stale states | Initial candidate, extend/verify | Live data or honest unavailable state, no fake synchronization |
| 11. Onboarding and authentication: step progression, input focus, actual available sign-in actions and safe errors | Initial candidate, extend/verify | First-run video, back, skip where allowed, error with no fake provider |
| 12. Briefing and live: real freshness, refresh, category/filter count, failure and retry | Initial candidate, extend/verify | Captures for fresh/stale/error; no false live indicator |
| 13. Account, settings, accessibility: original functional hierarchy, controls and previewable states | Initial candidate, extend/verify | Capture all relevant screens, largest type, contrast, reduced motion, RTL |
| 14. System affordances: haptics, native sheets, search, contextual menus only when supported by real actions | Extend/verify | Video and interaction tests on actual devices; no decorative or fictitious system features |

## Seven evidence gates
1. Brief: approved 45 targets plus extended requirements above.
2. References: reuse documented recent mobile reference and Open UI guides; distinguish source inspiration from finished design.
3. UX flows: include initial, loading, success, empty, error, disabled, permission, and return paths where applicable.
4. DESIGN.md and Figma: map additional screens and states to design tokens; update existing Figma file when free-tier quota permits. Currently not verified/final.
5. Native components: implement in existing SwiftUI files; no web wrapper, preserve actual storage, route access and localization.
6. Code validation: targeted simulator build and state checks for the exact candidate SHA; prior CI only validates its own SHA.
7. Design review and release harness: compare installed baseline against actual candidate captures and record interactions. Owner acceptance required before IPA. No IPA is authorized by this document.

The first candidate simulator run 51871055191 predates this extension. Do not treat it as evidence for the two revised source files. Perform a focused review of the extension in the next consolidated candidate run, rather than duplicate concurrent builds. Figma Starter quota and real-device visual acceptance remain unresolved.
