# VEKAID — Native UX design contract (candidate)
Date: 2026-12-24. Applies to the native product, not the web shell. In case of conflict, preserve the owner-approved identity and existing data/functionality; obtain owner approval for changes to product behavior. This is a consolidation proposal, not new owner approval.

## Sources
- [Design Titanium Blue](../ios-native/DESIGN-TITANIUM-BLUE.md) and [identity provenance](../ios-native/DESIGN-PROVENANCE.md): canonical native tokens in VEKAIDDesign.swift.
- [Editorial handoff](../ios-native/APPROVED-EDITORIAL-2026-12-23.md): 45 approved static mockups; not a verified interactive prototype.
- [Native interaction candidate](../ios-native/NATIVE-UX-INTERACTION-2026-12-24.md): 26 reference apps and implemented/candidate interactions.
- [HIG matrix](../ios-native/HIG-LESSONS-MATRIX.md): source-to-screen traceability and historical evidence.
Reference applications inform principles, not copied layouts/assets. No new paid tools.
## Identity and structure
Graphite #0B0D10; secondary #12161B; primary #1A1F26; floating #252C35; ink #F3F5F7; muted #C5CCD5; liquid silver #AEB7C2; accent #7298C9; selected #B7D2F2. Accent denotes action, selection, progress only. Canonical code takes precedence over illustrative mockup values. Preserve original V, orbit and native dock, no generic decorative gradient or photos as substitutes for UX.
One primary action per screen; secondary actions progressively disclosed. Use system semantic typography and Dynamic Type, adaptive vertical layout, safe areas, consistent spacing (suggested 4/8/12/16/24/32 pt rhythm), at least 44x44pt targets. No clipped titles, gratuitous cards or giant blank heroes. Photographs only when they convey meaningful editorial content; never animate just to imply responsiveness.
## Native interaction contract
| Trigger | Response | Completion / recovery | Reduce Motion |
|---|---|---|---|
| Tab / dock tap or drag | Native selection, spatial continuity, subtle haptic | Preserve each tab's path and state | No spatial motion |
| New mission | Native sheet, keyboard and focus | Save persists; cancel doesn't write; reopen clean | Standard non-spatial transition |
| Mission complete | State changes after save; checkmark, haptic, count | Undo, persistence on relaunch; actual error if write fails | Immediate status |
| Open detail | Context-preserving native zoom when appropriate | Back returns to correct position; edge swipe where supported | Standard transition |
| Academy answer | Selection then confirm, feedback and progress | Real scoring and review persistence; no fake progress | Immediate feedback |
| Intel refresh | Native progress indicator only while loading | Real freshness/source; stale, error and empty states distinct | No decorative loop |
| Profile | Native settings, clear account boundaries | Honest guest/local state; destructive confirmation | Standard transition |

Motion timings from prior editorial handoff are hypotheses, not performance measurements. Prefer platform-native springs/system transitions; verify on device. No WebView, fake network, simulated auth or fabricated live news in production.
## States
Every critical interaction: default, pressed, selected, loading, success, empty, error/disabled, accessibility alternative as applicable. Never claim persistence, synchronization or auth unless supported; preserve 16 languages, RTL, reduced transparency, increased contrast, all feature gates and storage boundaries.
## Review gate
No production merge based on compilation alone. Follow REVIEW.md and record evidence bound to candidate SHA. Owner confirmation on iPhone is required for UX acceptance.
