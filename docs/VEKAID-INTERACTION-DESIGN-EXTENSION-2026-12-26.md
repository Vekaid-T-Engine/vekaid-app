# VEKAID — Interaction design extension: selection for visual review (26 Dec 2026)

This is the next design contract, not an assertion that new UI has been implemented. Keep the 45 approved designs, their real current routes, and the Apple-native candidate 091703701e49188c470b54a64825e08f8d8624e9. Do not modify its source or restart the running simulator review just for this document. No new paid service. No copied interfaces, artwork, commercial assets, invented status or fabricated charts.

## References consulted
- [2026 Apple Design Awards](https://developer.apple.com/design/awards/): Moonlitt (interaction), Tide Guide (data and animations), The Outsiders (training visualization), (Not Boring) Camera (tactile controls), Structured (timeline and accessibility), Detail (focused tool surfaces).
- [2026 App Store Awards](https://developer.apple.com/app-store/app-store-awards-2026/): ElevenReader, Cosmos, Paste, Unedo, Brilliant and Pocket Casts on iPhone.
- [ElevenReader](https://apps.apple.com/us/app/elevenreader-read-books-aloud/id6479373050): visible text-following and playback controls; use native on-device speech already present, no ElevenLabs purchase or API.
- [Cosmos](https://apps.apple.com/us/app/cosmos-search-discover/id1577975475): curated discovery and saved collections. No network feed, image/color search or social features implied.
- [Paste](https://apps.apple.com/us/app/paste-limitless-clipboard/id967805235): visual local item previews and pinned material. No clipboard surveillance, new subscription or account sync.
- [Unedo](https://apps.apple.com/us/app/unedo-spanish-games-stories/id6503170902): practice embedded in context and meaningful revisiting. Use existing Academy data, not another curriculum.
- Existing approved Open UI guides and 26 app references remain in the design library.

## Concrete design proposals, to implement in one consolidated UX lot after current candidate evidence
| ID | VEKAID surface and proposed visual | Interaction contract and real source of truth |
|---|---|---|
| A | Home: Today's focus as an editorial composition, a single large action followed by compact secondary modules rather than equal cards | Tap resumes existing next mission or study route; no fake score, no repeated header; original photos only where contextual |
| B | Work: timeline-like grouping of actual active/finished records instead of repeated tiles | Tap state, real persisted completion, reversible transition; group on real available metadata only (no invented dates) |
| C | Work/Academy: restrained Swift Charts visualization of actual progress | Selection reveals exact real count; empty data shows empty state; use only persisted history, no synthetic graph |
| D | Academy: immediate answer-to-explanation transition with a visual step rail, expandable explanation and next step | Correctness and next review come from current scoring engine; don't bypass save or fabricate a lesson; accessibility labels and Reduce Motion |
| E | Academy roadmap: expandable vertical path with actual progress/checkpoints | Expand a real pathway; disclose completed vs pending; no invented badges or future certification guarantee |
| F | Intel reading: synchronized highlighted passage + compact native audio controls | Existing on-device voice availability, text range from actual speech delegate, pause/resume and rate only where supported, stop when navigation leaves; no paid TTS |
| G | Intel sources/live: visually distinct freshness, error and verified state | Actual source timestamp and refresh lifecycle; real contents, never simulate a live feed |
| H | Workspace: grouped native visual previews for note/text/link/file types | Safe previews of existing user-owned items; deep-link to original item, keep existing access and deletion confirmation; no upload/AI/clipboard telemetry |
| I | Workspace/Studio: contextual sheet, search and action previews | Real action buttons, original underlying stores; no new fake tools or duplicate search routes |
| J | All tabs: coordinated native transitions, scroll-edge and symbol feedback; selection is made visible without relying on color | Respect iOS material adaptation and system settings, preserve 44pt targets, RTL and app Reduce Motion; no always-running ornamental animation |
| K | Profile: editorial grouping of identity, account, preferences and accessibility | Actual account availability and settings remain; no fake sign-ins, no subscription reactivation |
| L | Onboarding: coherent gesture progression using actual page selection and available actions | First-run/guest/provider states remain genuine; back/skip only where already supported; no new permission prompt |

## Verify all seven gates
Brief and reference corpus documented. Wireframe mapping: each proposal has a named screen and behavior, not a finished Figma frame. Design system and native components: preserve typography, graphite/silver/titanium and paper reading surfaces, update token and motion contract when code changes. Figma existing Starter quota remains a blocker until proven otherwise. Compilation and native review must be tied to the exact candidate SHA, with screenshots for all 45 targets and new states; video is desirable but screenshots and interaction test receipts take priority if video would delay review. User visual acceptance precedes IPA. No claim of 100% in advance.
