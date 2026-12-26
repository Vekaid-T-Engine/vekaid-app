# Video 03 — first free release quality gate

Owner decision (21 December 2026): first release free; Premium disabled until genuine recurring value is defined. Additional budget: EUR 0. No merge or App Store submission authorized here.

Base: `624a8eb40a8f0783ac150fd0021f00d00d3926c4` (native redesign #181).
Reference: [existing Store Readiness #81, video crosswalk](https://github.com/Vekaid-T-Engine/Vekaid-AI-Ecosystem/pull/81#issuecomment-7924866613). This complements, not replaces, STORE-READINESS.md. Previous simulator results are historical; they are not results for this revision.

## Acceptance matrix

| # | Control | Evidence required before green | Current candidate |
|---|---|---|---|
| 1 | App icon | Original icon assets and archive render verified at candidate SHA | Existing, requalify |
| 2 | App Store screenshots | Authentic candidate captures, provenance SHA-256, Apple dimensions | Historical pack V4; candidate captures pending |
| 3 | ASO | FR/EN draft, character/byte limits, claims match implemented features; submit later | Draft supplied in store-metadata-free.json |
| 4 | Privacy | Published HTTPS privacy/support/deletion pages, configured links, manifest and actual data flows | Local diagnostic disclosure added; publication pending |
| 5 | Permissions | Camera rationale and refusal, fallback input; actual device prompts | Existing tests, candidate device run pending |
| 6 | Onboarding | Clean launch, guest and initial navigation | Existing tests, candidate CI pending |
| 7 | Paywall | Free-first; no paid products or purchase in distributed build, verified Xcode test-only | Gate implemented, tests pending |
| 8 | Restore | Visible restore, local StoreKit entitlement test; real Apple transaction separately | Existing restore retained; hosted tests pending |
| 9 | Terms | No promotional paid offers for free launch; known test terms only; existing management/restore preserved | Free release gate implemented; paid terms N/A in free release |
| 10 | Haptics | Semantic feedback verified on physical iPhone | Existing code, physical run pending |
| 11 | Dark mode | Contrast and visual capture, design tokens and opaque fallback | Existing tests; candidate CI/captures pending |
| 12 | Empty states | Real empty state, filter no-results clear, action to create mission/note | Clear filter actions added; candidate test pending |
| 13 | Offline | Cold offline launch, retained local content, stale network source indication and reconnect | Existing coverage; candidate CI/device pending |
| 14 | Loading | Bounded StoreKit response, loading and retry/error states for workspace | Improvements implemented; candidate CI pending |
| 15 | Crash reports | MetricKit subscriber + count/date only, no raw payload; test aggregation; observe real diagnostic when delivered | Implemented, tests and OS delivery pending |
| 16 | Analytics | No tracking SDK or event transmission by decision, audit manifest and network paths | No external analytics added; audit pending |
| 17 | Account deletion | Guest/local, authorized provider account, network failure/retry/revocation | Existing journeys; external provider/device check pending |
| 18 | Accessibility | Dynamic Type/RTL/VoiceOver/reduced motion and contrast, new actions labeled | Existing and new labels; candidate CI and physical VoiceOver pending |
| 19 | TestFlight | Distribution signing / App Store Connect and real TestFlight install | Blocked: Apple developer program/access |
| 20 | App Review guidelines | Evidence for all applicable checks, no placeholders, revalidate guidelines at submission | Readiness review pending; no Apple approval implied |

## Capture rule

Reuse the existing V4 creative template and its verifier; never reuse outdated native pixels as the release candidate. The existing V4 proof record contains seven 1206x2622 authentic composites and a tamper rejection. Regenerate native captures only after the actual candidate simulator build is available. Pin source commit, target, original image hashes, export hashes and dimensions. Capture icon and relevant new empty/diagnostic states separately. No screenshots of prototype pages or debug-only offers for the distributed sheet.

## Evidence sequence

1. One consolidated existing iOS CI run (standard public-repo runners; do not purchase extra minutes), then bind test/capture artifacts to exact head SHA.
2. Independent code/security review of the diff; use current Harness/Guardian evidence, not duplicate runs. No merge based on source-only checks.
3. Physical iPhone recipe for haptics, real permissions, offline/reconnection and VoiceOver; a simulator cannot establish these facts.
4. Publish and verify the actual HTTPS support/privacy/deletion routes; set the verified URLs in the build. Do not invent URLs or submit unpublished pages.
5. Keep TestFlight and real Apple provider/production StoreKit blocked until owner account resolution. Real paid subscriptions are out of scope of the free release.

No green result is asserted by this file. Source-level implementation is distinct from compilation, functional verification, distribution and review.

## Optional editorial opportunity — video 12

After the exact candidate has been validated, reuse its evidence and approved store metadata to finalize the [App Store Featuring nomination draft](APP-STORE-FEATURING-VIDEO-12.md). This is a separate, optional marketing procedure, not a 21st release acceptance condition. No submission, selection or downloads are claimed; owner access and decision remain prerequisites.
