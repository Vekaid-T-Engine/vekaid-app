# Design Review — evidence gate
Use for each candidate. PASS requires a linked artifact/measurement for that exact SHA and environment. FAIL requires repro and corrective action. UNVERIFIED is not PASS. A prototype audit never establishes native behavior. No release certification until applicable gates pass and owner accepts on iPhone.
| Check | Method / threshold | Evidence |
|---|---|---|
| Identity / tokens | Compare to DESIGN.md and actual Swift source; no new unjustified color literals | pending native |
| Hierarchy | One primary action, no unexplained dead end, no giant gaps or clipped headings | pending native |
| Contrast | Measure text/background per actual state (4.5:1 normal text; 3:1 large text); controls and focus 3:1 where applicable | pending native |
| Targets & layout | 44x44pt minimum interactive areas, compact width/large type/RTL, safe areas | pending native |
| Navigation | Five tabs, back, sheet cancel, saved data, filters, state preservation | targeted build 40 pending |
| Motion & haptics | Capture actual gestures and transitions; reduced motion alternative; measure stutter using actual device/simulator instrumentation if available | pending native |
| Empty/loading/error | Controlled cases, real result/source; accessible recovery | pending native |
| Academy and Intel | Correct scoring, genuine source/freshness, no fabricated results | pending native |
| Accounts / privacy | Guest, account isolation, internal hidden, truthful unavailable providers | pending native |
| Device acceptance | Owner tests exact IPA, records version, feedback and recordings | pending owner |

Existing historical tests and screenshots document previous candidates, not current acceptance. Build 40 commit 0e4dc3d4a66ee5a0fc262c43d7d85ec478de78a9: IPA run 51642949311; targeted simulator review run 51642949397. Link current conclusions in a later review rather than assume success.

## Prototype-only evidence (24 December 2026)
- PASS: local Node DOM-facade check (check-prototype.cjs): JS parsing, save/cancel/reopen, completion/undo, answer feedback, Intel demo provenance, reduce-motion state, five tab render paths.
- UNVERIFIED: actual browser layout, gesture fidelity, screen reader, pixel contrast and motion; local Chromium could not start because its executable was missing. No dependency download or paid test was attempted. The prototype is deliberately browser-only and uses transient illustrative state; native persistence/haptics are not proven by this check.
- Review status: partial; native release remains UNVERIFIED.
