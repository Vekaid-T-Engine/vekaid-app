# VEKAID Native — product refonte candidate
**Baseline:** PR #177, commit `8647e725f6785bd808ed7952b9c4797a0f2c088b` (build 31). Isolated branch; no merge or release authorization. No new dependency or service.

## Product design
The previous product was technically assembled but visually repetitive. Keep the existing Graphite / Liquid Silver / Titanium Blue palette, authentic VEKAID assets and data, restrained motion, and the five native routes. No web view or generated fake metrics.

- Home: compact signature orbit, search and primary routes in the first viewport, a real next action, briefing, then personal progress and source coverage. Mission counts remain derived from real local records.
- Work: editorial section hierarchy, clear empty states, named fields and mission state; preserve CRUD, import, persistence and existing routing. Studio: adaptive visual index of four real project kinds with actual counts.
- Academy: progress and next real lesson, clearer list and lesson layout. Preserve curriculum, review, career, certification, storage and migration.
- Intel: actual offline headline and source first, explicit briefing action; Live shows genuine connection state and does not fabricate measurements. Device authorization remains unchanged.
- Profile and onboarding: clear account state, goal and guest pathways; available authentication options first. Inactive providers are still explicitly inactive, not represented as working. Commercial, privacy and deletion paths retained.
- Shell: native system typographic hierarchy; safe-area dock instead of obscuring scrollable content; retain drag/tap, original iconography and Reduce Motion. Recreate List/Form backing views when writing direction changes, rather than relaunching the app; the physical RTL regression still needs validation.

## Reference traceability
Reviewed all 20 contact sheets in the existing VEKAID reference archive (six sampled frames per sheet). They are not 20 interface designs; commercial and launch advice is separate from product implementation. No third-party artwork or proprietary interface was copied.

| Boards | Principles and disposition |
|---|---|
| 01–02 | App Store release checklist, monetization/readiness; separate from visual refonte, no unproved launch claims. |
| 03 | Explain user benefit and handle uncertainty; no invented price, social proof or entitlement. |
| 04 | Native navigation and interaction: retain drag and native tabs, prevent obstruction. |
| 05 | Hick, Fitts, Tesler, goal gradient and Doherty: prioritize primary actions, visible real progress, adequate touch targets. |
| 06 | Broken journeys and feedback: add executable UI regressions; no surveillance/analytics SDK introduced. |
| 07 | Polish, page movement and forms: avoid content jumping and overlapping navigation; named field persists while typing. |
| 08 | Localized pricing: existing StoreKit remains authoritative; no hard-coded price. |
| 09 | Context menus: avoid adding hidden primary actions; use native controls and clear entry points. |
| 10 | Acquisition/affiliate strategy: out of scope, no fabricated revenue. |
| 11 | Distinct brand and layered hierarchy: restrained graphite, existing V mark/orbit, contrast and type. |
| 12 | Layout and typography references: editorial list and dashboard-specific structures, not one repeated card. |
| 13 | Glass navigation: preserve system Liquid Glass where supported, subdued graphite fallback. |
| 14 | Polish: meaningful type scale, spacing and visual alignment. |
| 15 | Agent workflow: retain verification gates; not a new product feature. |
| 16 | Dark theme depth: existing tested RGB tokens, restrained elevation and focal accent. |
| 17 | Acquisition and focus: defer to launch; no growth claims. |
| 18 | Learn separated animation/type/layout principles from high-quality products, not their assets. |
| 19–20 | Marketing and paid conversion: out of visual scope; no new tracking or payment assumptions. |

External reference principles: Apple Human Interface Guidelines — [tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars), [typography](https://developer.apple.com/design/human-interface-guidelines/typography), [layout](https://developer.apple.com/design/human-interface-guidelines/layout). Additional patterns reviewed: Things (task grouping), Brilliant (learning progression), NetNewsWire (editorial hierarchy). Existing guidance: HIG-LESSONS-MATRIX.md, DESIGN-TITANIUM-BLUE.md, HANDOFF-VEKAID-NATIVE.md, universal workflow Mission Gate, Knowledge Index, Engineering Governance, Design Reference Library and Anti-AI Slop, and prior UX video release learning. Scope is native refonte only; actual runtime behavior must be proved.

## ProofGate / release gates
| Gate | State at implementation |
|---|---|
| Exact base and isolated branch | Verified source SHA and base tree `d63e702cdf01876e0efe3804e005db9cfd642db7`. |
| Static regressions | 14 Swift files: existing literal accessibility identifiers retained; whitespace and lexical delimiter regression checked; 12 RGB literals unchanged; existing CI workflow unchanged. NOT a Swift compile. |
| Tests | Two new XCUI scenarios: home search/dock separation and RTL-to-LTR without relaunch, with screenshots. Existing tests not weakened. |
| Native compiler, iOS 18 and 26 packages/UI/internal CI | Pending; local Linux environment has no Xcode/Swift toolchain. |
| Visual proof | Pending rendered native screenshots, particularly home, studio, Academy, Intel, profile, onboarding; compare to the rejected build and review glyph direction. |
| Accessibility | Pending actual Dynamic Type, VoiceOver, Reduce Motion, contrast and touch target checks. Retained existing labels and semantics. |
| Security/data | Authentication and storage implementation, dependencies and workflow untouched; runtime regression/security checks pending. Not an authentication fix. |
| Independent review, signed device build, actual iPhone | Pending. No release or App Store readiness claim. |
| Cost | No new paid service, dependency or subscription. Use only standard public-repository CI; billing not independently audited in this session. |

Release is blocked until build and regression evidence is green, screenshots are actually reviewed, critical reported defects are resolved, and the device candidate is accepted. A test count is not UX acceptance.


## Follow-up — first CI result
Run 50277611295: SwiftUI package 278 tests including one skipped, zero failures; app UI 52 tests, 2 failures. Both new refonte scenarios passed. SDK 26 job cancelled, commercial UI suite failed, packaging skipped; no Appetize archive from this run. Failure details from genuine CI logs:
- ProductJourneyTests.testWorkOffersAtlasMigrationWithoutReplacingMissions: XCTest found the row text but failed scrolling it into view (computed hit point -1,-1); JSON chooser never appeared. Move the import entry to primary quick access, before potentially unbounded missions; retain the storage guard and original import closure.
- NativeCommercialExperienceJourneyTests.testAccountCentreShowsGuestPremiumOffersPrivacyAndSupport: privacy pending element never appeared after tapping account privacy; project.yml has no configured privacy URL. Bring privacy/support immediately after Premium and expose the existing explicit policy status before the informational rows. Root cause of the second failure remains a hypothesis until native repro/retest.
- Accessibility audit logs also flagged contrast; review separately with visual proof, not treated as an automatic pass.

No tests disabled, altered or relaxed. Repeat native CI on the follow-up commit before declaring either correction passed. No physical or Appetize acceptance yet.
