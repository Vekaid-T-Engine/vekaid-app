# VEKAID — Native Experience
Direction approved 2026-12-01: mobile premium experience inspired by Skyward, without copying assets or screens. Keep existing monochrome V identity and PWA; zero additional spend.
## Delivery sequence
1. Shared motion tokens and tactile navigation: staged section reveal, icon feedback, material depth. First implementation in index.html; consolidate after regression testing.
2. Cinematic V launch: no white flash, no artificial waiting, bounded exit and offline fallback. Preserve existing launch logic until measured.
3. Authentication: immersive presentation of existing real providers only; no fake login, token exposure or weakening of authorization. Audit provider availability before implementing.
4. Intelligent loading: real request lifecycle, skeletons only while pending, error/retry/offline and stale-data timestamps; no invented metrics or progress.
5. Mission Control: animate real state changes, consistent hierarchy, accessible touch targets, preserve Guardian, security, live intelligence, translations and briefing.
6. Navigation: preserve back/forward, keyboard, safe areas, scroll restoration, focus and existing actions. No gesture that conflicts with OS or browser.
7. Native feasibility: evaluate Flutter separately only if PWA limitations are demonstrated; no migration or paid dependencies approved.
## Acceptance gates
- Chromium and WebKit desktop/mobile; 320/390/430px and 1440px, physical iPhone standalone and browser.
- Record cold/warm/offline launch, login, navigation, loading success/failure, reduced motion and keyboard.
- Aim for 60 FPS on supported devices, measure frame times; no unsupported performance claims.
- Verify CSP, Guardian, real data, locale switching, daily briefing, offline cache, no horizontal overflow or broken actions.
- Respect OS and app reduced-motion settings; no perpetual decorative animation or blocking overlays.
- Existing CI must pass; review conflicts with Guardian, translation and other agents before merging. No production release without verified deployment and rollback.
## Current evidence
Foundation only: CSS changes to existing shell. Authentication, loading, cinematic launch and Mission Control functional redesign not implemented by this commit. Browser and physical-device validation pending.
