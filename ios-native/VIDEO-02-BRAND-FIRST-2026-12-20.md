# Video 02 — brand-first native dashboard

Date: 2026-12-20. Cumulative branch: chatgpt/native-product-rebuild-20261219 (PR #181).
Parent: 5ea480f1ff9e59058c109d02b8747305eb70b9ea. No production merge, no new SDK, no paid CI.

## Reference and analysis

Private source: 49.1 seconds, 512×910, 30 fps, SHA-256 `49b937a95b75cd9dc421e5bcea98b11ebf73a2856dbc4a4b263f752fd3b049a3`. Inspected the entire timeline in sparse frames and focused windows (1–12, 14–36 seconds); visual labels and on-screen captions only. Audio is present but not perceptible in this environment. No third-party artwork, typography, marks, code or financial data copied.

| Time | Visible lesson | VEKAID decision |
| --- | --- | --- |
| 0–7 s | Remove excessive gradient avatars, chart glows and tinted icon wells | Real V and unboxed search/profile buttons; no decorative animated radar on Home or arbitrary chart glow |
| 7–12 s | Brand, not a greeting | Top-left VEKAID with original silver V; direct search and Profile actions; generic Today heading removed |
| 12–16 s | One brand accent | Preserve Titanium Blue, Silver and Graphite tokens; no imported reference palette; first video's one primary CTA stays |
| 16–24 s | Important information first; blurred brand shape behind glass | One elevated local mission summary with original V frosted into the graphite surface; solid fallback with Reduce Transparency / Increased Contrast |
| 24–29 s | Visual mark geometry reused; navigate the graph | Two real, proportional rounded progress marks echo rounded V strokes; both tap into the corresponding existing Work filter. No invented monthly time series: the available summary is a present-state snapshot, so a destructive or misleading time scrub is not appropriate |
| 30–49 s | Detail coherence beats superficial recoloring | Brand masthead + real data card + isolated next action + existing secondary routes. No financial UI or borrowed visual identity |

## Acceptance and evidence

- Home brand, total from the local mission state, active/completed proportions and labels; empty state shows 0 with empty tracks, not fictitious bars.
- Loading and unavailable remain separate and never show a fabricated count. No network request or storage mutation added.
- Both count buttons route to correct filters and the existing all-missions action resets the filter; Profile and search lead to real existing routes; skills evidence remains accessible.
- Existing next action remains uniquely prominent; all five dock routes and workspace still available, no account/sync/StoreKit changes.
- Reuse the official V, semantic colors, localized core strings, RTL-aware SwiftUI layouts, Dynamic Type fallback and 44pt+ targets. Contrast and reduced-transparency fallback at the card level. No additional looping animation.
- Unit tests: real counts, mixed/empty/all-completed/loading/failure and invalid/overflow values; UI journey: brand, active/completed/all filters, Profile. Tests added, not run locally (no Xcode/Swift toolchain).
- Local static checks: six changed Swift files, 0 errors in delimiter/identifier/route/token/whitespace checks. Solid-token contrast: ink 15.15:1, muted 10.23:1, titanium 5.56:1, silver 8.16:1 on raised graphite; CTA text 6.53:1. These are not measurements of rendered material contrast.
- Simulator build, runtime visual/interactions, independent review, VoiceOver/RTL/Dynamic Type on target, physical test remain pending until observed; no release qualification claimed.

References consulted: Apple HIG Branding, Color, Materials, Charts (2026-12-20), and local Workflow knowledge index, Mission Gate, Anti-AI Slop, Design Reference Library, Core UX and Engineering Governance. No third-party assets or dependencies.

ProofGate: verify the exact branch head; compare Limrun build/install log; inspect actual Home, each filter, workspace back, profile and previous CTA. Keep evidence separate from production, and no fabricated PASS.
