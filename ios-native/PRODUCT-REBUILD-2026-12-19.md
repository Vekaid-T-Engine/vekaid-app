# VEKAID — rebuild product layouts — 2026-12-19

## Why another branch
The owner judged the PR #180 candidate in Appetize too similar to its predecessor. Preserve that candidate as the comparison baseline; do not merge or supersede it automatically. Start at `ebb42c430fceb132cf89c1ad02584b81b8c1bb23`. The actual UX acceptance must come from rendered native screenshots and the owner, not the number of source changes.

## Structural changes
- **Shell:** tab navigation content and the original drag/tap dock are siblings in a vertical layout, not a safe-area-inset child. Existing route paths, local data and direction settings remain.
- **Home:** replace the stacked hero-and-tools treatment with an independent command surface, conspicuous two-route grid, distinct next-action region and separate actual briefing/progress/source coverage. Existing V and orbit remain authentic, not fabricated.
- **Work:** replace UIKit-backed List with a scrollable native composition, explicit editable creation controls, import, compact creative tools, filter and independently tappable mission cards. Retain the actual save, editing, import, storage and search mechanisms. Arabic journey checks the new scroll viewport instead of the obsolete collection view.
- **Academy:** replace the list with a learning surface: real review progression, actionable next lesson, adaptive course-path shortcuts, separate settings/backup panel and lazy lesson cards; retain review logic and local curriculum.
- **Intel:** editorial lead article with actual origin/freshness, prominent briefing action, separate live/code tiles and gated source routes.
- **Studio:** feature the first actual project kind in a full-width primary action, not four equally weighted tiles. Remaining project kinds stay in a native adaptive grid.
- **Profile:** more prominent account identity; retain native settings controls and localized account, privacy and support paths.

Reference decisions are based on the reviewed 20-board design archive and HIG/Things/Brilliant/NetNewsWire principles documented in PRODUCT-REFONTE-2026-12-18.md: focused primary actions, editorial hierarchy, target geometry, goal gradient, graphite depth and adaptive typography. No copying of proprietary interfaces/assets. No new services, dependency, analytics, mock figures or authentication claims. No palette literals changed.

## ProofGate
- Local static check **passed** 7 Swift files: previous literal accessibility identifiers preserved; whitespace and lexical delimiter regression checked. Diff: 333 insertions, 169 deletions before this document. This is not a native compile.
- Added real UI scenario for the five native entry screens with screenshots and hit-target/dock geometry, in addition to prior tests. Adapted only the Arabic test's viewport query to the intentionally changed implementation; retained its existence, hit and editor assertions.
- Compilation and UI tests on iOS 18 and 26: **pending**; local machine lacks Xcode and Swift.
- Visual QA: compare Home, Work, Academy, Intel, Profile, Studio and onboarding against the rejected candidate; do not label candidate approved solely because UI tests pass.
- Existing PR #180 failed two distinct UI scenarios on iOS 26 (mission/editor reachability and account flow) and Arabic on both SDKs; no assumption these are fixed until rerun. Account flow remains subject to investigation.
- Require actual compiled artifact, matching source tree, no disabling failing tests, accessible Dynamic Type/RTL/Reduce Motion and physical-device review. Appetize only after qualified candidate; keep earlier preview until replaced deliberately.
- Budget: no paid service introduced; CI billing not independently audited. No native release or fusion authorized.


## Recette 19 December — correction following first native CI

- Run 50512745638 compiled both SDKs; 278 package tests each, 1 skipped, 0 failures. iOS 18: 51/53 UI passed; iOS 26: 52/53 passed. Product rebuild geometry and Arabic mission editor passed both. Exact prior candidate: head a99a17d53669270920a8cddb21123ad21a64e375, merge tree 21ac6c440bf9f986bc82049a4ce6e45fe33744ec.
- Actual iOS 26 screenshot artifact 17321756187 opened and six product spaces inspected: the main compositions changed, but the academy evidence row was squeezed into a narrow third tile, the compact orbit wordmarks collided, and the Studio voice tile was orphaned. Move the two secondary rows full-width and suppress orbit words only at compact sizes. Keep real project counts and existing assets.
- Guest/registered account: move the honest local-only sync state beside the identity, not below the off-screen export section. Do not claim or enable synchronization. Keep account creation, sign-out, deletion, Premium, export, support and privacy. The UI test requires the state to be visible and genuinely hit-testable.
- Account isolation journey: the previous log shows the primary Home grid button was absent from the accessibility tree after selecting a profile lower in the scroll view. Keep the primary pair eager and scroll toward top to reach the original element; strengthen the assertion to require existence and hittability before tapping. No test removed or skipped.
- Preview ZIP artifact 17319723659 downloaded; its inner SHA256 verified, universal x86_64/arm64, SDK 26.2, tree matches the tested candidate. This is diagnostic preview evidence, not release approval. A new complete CI run and matching new artifact are required for qualification. No production upload or merge authorized.
