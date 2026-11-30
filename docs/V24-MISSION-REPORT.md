# VEKAID — Autonomous engineering mission (V24 candidate) — report

Date: 2026-11-29 · Branch: `claude/vekaid-v24-autonomous-engineering-qn3ffn` · Author: Claude Code (cloud session)

## 0. Starting point (verified, not assumed)

| Item | Observed |
|---|---|
| `main` SHA at start | `a1ffb6766ad4babe305060eb9e396409fbe2f12c` ("Recompose the Like An Elephant Premium experience (#120)") |
| `release.json` on main | `{"version":"23.50.1"}` |
| Public deployment | `index.html`, `service-worker.js`, `v23-core.js`, `release.json` fetched from GitHub Pages are **byte-identical** to main (Pages build for `a1ffb67` succeeded 2026-11-29 20:48 UTC). |
| CI on `a1ffb67` | Quality Gate, Accessibility, Publication security, Live Intelligence, Cross-project quality, Restaurant demo, Pages: all `success`. |
| Open PRs | #3, #4, #7, #8, #23, #25, #38, #39, #45, #47 (draft), #49 (draft), #50, #95 — none touch the files changed here except #45/#3 (motion, index.html) and #25/#4/#7 (tests); see §9. |

**Version decision:** this mission does **not** bump `release.json` to 24.0. The changes are targeted fixes (navigation, data protection, layout stability, one translation drift, CI hardening). They are real and tested but do not constitute a major evolution; V24.0 would be an unsupported claim.

## 1. Defects found and fixed (each with a failing-then-passing test)

| # | Defect (evidence before) | Fix | Test (fails on `a1ffb67`, passes after) |
|---|---|---|---|
| 1 | **Back navigation leaves the app.** With Learn + Academy open on mobile, one browser/system back went to `about:blank` (no `pushState`/`popstate` anywhere in the code). | New `navigation-history.js`: each `.v23-layer` panel gets a history entry (state only, URL unchanged). Back closes the top panel through its own close button (focus restoration unchanged); closing in the UI/Escape consumes the entry; dock switches never pile up entries. Kept outside `v23-core.js` (at budget). | `tests/navigation-history.cjs` §1–3 — fails "first back stays in VEKAID" on `a1ffb67`. |
| 2 | **Silent data replacement on mission import.** Importing a valid missions JSON replaced all existing missions without confirmation or backup. | Confirmation when missions exist; the replaced list is kept in `localStorage['vekaid.atlas.v5.offline.before-import'].backups` (3 most recent distinct lists); an identical re-import is a no-op; if the backup or the save cannot be written, the import is refused and the current missions are kept. No restore button yet (recovery via the stored key) — backlog. | `tests/navigation-history.cjs` §4 — fails "dismissed confirmation keeps existing missions" on `a1ffb67`. |
| 3 | **Mobile launch layout shift CLS 1.27** (Chromium 390×844). Cause: the shell's layout rules (`.v20-field` canvas geometry, header buttons) live in `<style>` blocks deep in `<body>` and are parsed after first paint. | Early copy of the layout-only declarations in `<head>` (`#vekaid-layout-early`). Late originals untouched and still last in the cascade ⇒ final rendering unchanged: **11/11 screenshots byte-identical** (390, 320, 1366 px; all dock tabs). | `tests/navigation-history.cjs` §5 (guard < 0.2) — fails with 1.275 on `a1ffb67`. Measured after: 0.07–0.13 (varies per run). Remaining shift: the `motion-switch` button injected into the header by script — not fixed (would require changing that script; occurs under the launch overlay). |
| 4 | **French residue "Veille · Actualités mondiales"** in 12 locales (es, it, pt, ja, ko, ar, ru, hi, tr, vi, nl, id). Cause: key drift — the label was renamed but packs still keyed the old "Daily Briefing · Actualités mondiales". | Each pack gets the new key with **its own existing translation** of the old key (no new translation invented). Key added to `localization-required.json` so future drift fails `tests/coverage-required.cjs`. | `tests/coverage-required.cjs` now requires 92 keys (was 91). Runtime residue after fix: only native language names in the language picker (intentional). |

## 2. Security (Phase 2)

Tested / reviewed, with residual risk:

- **XSS sinks:** every `innerHTML` in root JS modules was scanned for unescaped interpolation; the two hits were false positives (caller-built HTML of escaped parts; constant status text). `esc()` covers `& < > " '`. **No exploitable sink found** (static review, not a pentest).
- **JSON imports (6 handlers):** all size-limited, `JSON.parse` in try/catch, schema-checked; GitHub snapshot links are built from integers only (no `javascript:` URL injection). Only data-loss issue was #2 above.
- **CSP:** meta CSP present; still `'unsafe-inline'` for scripts/styles (pre-existing, documented in `SECURITY.md`). Meta CSP cannot set `frame-ancestors` → **clickjacking protection is not available on GitHub Pages** (no custom headers). Residual, documented.
- **GitHub Actions:** `autonomy-engine.yml` and `webkit-visual.yml` had no `permissions:` block (inherited repository default token scope) → now `contents: read`. `webkit-visual.yml` installed **unpinned** `playwright` → pinned to `1.56.1` (as in other workflows). Two workflows keep `contents: write`, but only trigger on dedicated locale branches (unchanged). Third-party actions are all `actions/*`; most pinned by tag, some by SHA (unchanged).
- **Secrets:** Quality Gate patterns re-run green; no secret added.
- **Telemetry honesty:** `Math.random` is used only for quiz answer order and IDs — no fabricated CPU/GPU/RAM values found in the audited code paths.
- **Not done:** no penetration test, no ZAP/Bandit run (that is open PR #95), no dependency CVE audit beyond pinning (the app has no runtime npm dependencies).

## 3. Measurements (Chromium headless, local static server, same machine)

| Metric | Before (`a1ffb67`) | After |
|---|---|---|
| Mobile CLS (390×844) | **1.275** | **0.07–0.13** |
| Desktop CLS (1366×900) | 0.010 | 0.013 |
| LCP mobile / desktop | 232 / 300 ms | 200 / 316 ms |
| Requests / transfer | 16 / 660 KB | 17 / 665 KB (+1 module, 2.6 KB) |
| Console errors / failed requests | 0 / 0 | 0 / 0 |
| axe-core (7 audited states, WCAG 2.2 AA tags) | 0 violations | 0 violations |
| Back with 2 panels open | leaves app (`about:blank`) | closes one panel, stays in app |

Local server timings are not field data; Lighthouse was not run.

## 4. PWA (Phase 9)

`tests/pwa-migration.cjs` (Chromium, persistent profile): installs a "previous release" service worker, writes missions (localStorage), language preference and an IndexedDB `meta` record, then serves the current service worker. Verified: data and preference survive; the previous shell cache is deleted; the new module is precached; the updated shell starts **offline**.

Distinction kept: **Chromium automated** = tested. **WebKit** = not runnable in this container (only Chromium is installed); CI job `webkit-visual.yml` exists. **Safari on a physical iPhone / installed PWA** = **not tested** — see protocol §7.

## 5. Tests and CI

All local suites green after the change: 20 Node regression scripts, 28 `node --test` cases, Python bridge tests, `accessibility-browser.cjs`, and the two new browser tests. CI wiring: both new browser tests run in `accessibility.yml` (push + PR on main); `quality-gate.yml` syntax-checks the new module.

## 5b. Independent review (Phase 15)

Reviewer: a separate Claude subagent with no part in writing the change, given only the diff and context. Limits: same model family, same container (Chromium only); it is not Codex and not a human reviewer. Result: **no blocking finding**. Confirmed and fixed in a follow-up commit:
- compiled `__pycache__/*.pyc` files had been committed by accident → removed, `.gitignore` added;
- after a reload (or a non-bfcache return / forward button), stale panel entries made some back presses do nothing → the module now steps back to the base entry on load and skips panel entries without a panel (new test case);
- single-slot import backup could lose the original list after two imports, and `persist()` failure was ignored → 3 distinct backups, identical imports are no-ops, failed save is refused (new test cases);
- precache could store a stale HTTP-cached copy (GitHub Pages `max-age=600`) → install now fetches with `cache:'reload'`.
Accepted as residual: new import messages are French-only (legacy desktop view); `ignorePops` is a counter (no misbehaviour reproduced); tests use fixed waits; CLS guard is 0.2, measured values 0.07–0.13 are not all below the 0.1 "good" mark.

Pixel identity re-check after the follow-up: 9/11 screens byte-identical; the 2 home screens differ by 11 px in the header, and a control run of the original against itself differs by 14 px in the same area (non-deterministic content), so the difference is not caused by this change.

## 6. Scores (same grid, self-assessed — not an independent rating)

| Criterion | Max | Before | After | Reason for change |
|---|---|---|---|---|
| Design | 15 | 13 | 13 | Identity intentionally unchanged (pixel-identical). |
| UX | 15 | 11 | 13 | Back navigation; no launch reflow. |
| Features | 20 | 16 | 17 | Import no longer destroys data silently. |
| Security | 15 | 12 | 13 | Least-privilege CI, pinned tooling; CSP `unsafe-inline` and no clickjacking header remain. |
| Performance | 10 | 7 | 8 | CLS 1.27 → ~0.1. |
| Code quality | 10 | 6 | 7 | New logic as an isolated module; `index.html` monolith and `v23-core.js` at 99,958/100,000 bytes remain. |
| A11y & l10n | 5 | 4 | 4 | One drift fixed; full-depth translation audit still pending. |
| Traceability | 5 | 4 | 5 | Before/after evidence, failing-first tests, this report. |
| Autonomy | 5 | 4 | 4 | — |
| **Total** | 100 | **77** | **84** | Target 95 **not reached**; no inflation. |

## 7. iPhone acceptance protocol (≈5 min, Safari + installed PWA)

1. Open the public URL in Safari, wait for the V launch, then go to **Learn → Academy**. Edge-swipe from the left: Academy closes, Learn remains. Swipe again: Learn closes, VEKAID remains.
2. Installed PWA (Home Screen): repeat step 1. Note: iOS standalone mode may not offer a back swipe at all — record "no gesture" rather than "fail".
3. Watch the launch: the header must not jump when the V animation fades.
4. Settings → language 日本語, then العربية: Intel tab shortcut must not read "Veille · Actualités mondiales".
5. Desktop-width legacy view (iPad or Safari desktop) → Missions: create one mission, import a missions JSON, tap **Cancel**: the mission must remain.
6. After the update reaches the device: missions, language and Academy progress must still be present.
7. VoiceOver: open/close a panel with the back swipe; focus must land on the button that opened it.

## 8. Rollback

The change is one commit on top of `a1ffb67`, merged through one PR. Revert with `git revert <merge-commit>` (or the PR's "Revert" button). The new service worker cache name guarantees revert clients re-fetch the previous shell. User data: nothing is migrated or deleted; the only new key is `vekaid.atlas.v5.offline.before-import` (harmless if left).

## 9. Coordination and limits

- **Not modified:** SENTINEL repositories, ECHO +12, Windows tooling, `v23-core.js`, `release.json`, daily-briefing automation and its data, Guardian logic.
- **Not accessible from this session:** Vekaid-AI-Ecosystem (PR #70, #48, handoffs), sentinel-* repositories, the "prompt maître" conversation, Codex. GitHub access here is scoped to `vekaid-app` only, so their state was **not** verified. The six `lab-*` agents/skills could not be checked (they live outside this repository).
- **Possible overlap:** open PRs #45 and #3 edit `index.html`/motion; #4/#7/#25 edit tests. They predate main by days and were reported as conflicting; this branch does not resolve them.
- **Guardian:** not changed. Recommendation: add `tests/navigation-history.cjs` to the Guardian nightly run once this is merged (one line in `guardian.yml`).
- **Not done (honest backlog):** full-depth translation inventory (sub-panels, notifications, ARIA in legacy views — the `scripts/inventory-locales.cjs` tool needs `acorn`), `v23-core.js` modularisation, CSP without `unsafe-inline`, removal of the late `<style>` blocks from `<body>`, WebKit/iPhone evidence, Lighthouse, Live Intelligence / Guardian functional deep-dive.

## 10. Lessons for the Workflow Universel

1. Measure CLS in Chromium on every release: a 1.27 shift was invisible behind the launch overlay but real.
2. When a label is renamed, re-key translations in the same PR; `localization-required.json` must list user-visible headings.
3. Any panel/overlay system needs a history contract (open = entry, back = close) and a browser test.
4. Destructive imports require confirmation and a recoverable copy.
5. Every workflow declares `permissions:` explicitly; every installed tool has an exact version.

## 11. Handoff for other agents

Start from this report and the PR. Re-run: `node tests/navigation-history.cjs && node tests/pwa-migration.cjs` (needs Playwright + Chromium). Next highest-value tasks: (a) iPhone protocol §7 by the owner; (b) move the late `<body>` style blocks into a stylesheet (then delete `#vekaid-layout-early`); (c) extract a module from `v23-core.js` to restore budget headroom; (d) complete translation inventory with `acorn` installed in CI.

---

# Round 2 (2026-11-30) — modularisation, CSP, translations, Guardian, sweep

Owner validation of round 1: PR #121 (`6d91bfd`) accepted subject to the physical-iPhone protocol (§7).

## 12. PRs of round 2

| PR | Content | Independent review | Deployment check |
|---|---|---|---|
| #122 | `v23-data.js` (core 99,958 → 49,908 B); 10 inline scripts → `shell/*.js` (deferred, original order); CSP `script-src 'self'`; Quality Gate forbids inline scripts | Separate agent: byte-identical move, order preserved, ~30 Chromium flows identical, 0 CSP violation; 2 findings → fixed in PR C | Public files byte-identical to `fb06b7d`; live CSP `script-src 'self'`; 0 error |
| #123 (merged as `b42a444`, with PR C) | `{n}` templates + per-segment fallback in `translateLabel`; 12 keys × 15 locales; "dépôt" glossary (85 values); brand restoration (28); glossary/placeholder guard | Separate agent: 0 blocking; 2 should-fix (ko particle, vi wording, placeholder test) → fixed | Public files byte-identical to `b42a444` (21 files); live Chromium fr/ja/ar: 0 error, 0 CSP violation, back navigation OK, RTL OK, new cache only |
| PR C (in #123) | Every-action sweep, animation test, form labels, contrast, calendar-day briefing freshness, Guardian critical/warning split + post-deployment drift check, inline-check hardening, background image extracted (`index.html` 239 → 96 KB), `vekaid-verify` skill | see PR | see PR |
| #124 | 2 labels untranslated in all 15 locales + `tests/translate-literals.cjs`; service worker serves the cache when the network hangs or stalls (4 s, full body), with lie-fi tests | Separate agent: 0 blocking; stalled-body hang reproduced → fixed before merge | 19 public files identical to `f3a1af7`; live fr/ja/ar 0 error |
| #125 | "Édition du" (briefing issue) machine-translated as "to edit" in 13 locales → fixed + glossary guard; offline-start test uses a server-side outage | — (translation-only + test) | 30 public files identical to `e017510`; live ja "発行日 … · 過去の号" |

A regression was caught before shipping: externalising the inline scripts *synchronously* raised mobile CLS to 0.32–0.44; deferring them in the original order brought it to 0.036–0.09.

## 13. Measurements (Chromium, local static server)

| Metric | Start (`a1ffb67`) | After round 1 | After round 2 |
|---|---|---|---|
| Mobile CLS | 1.275 | 0.07–0.13 | **0.036–0.09** |
| `index.html` | 341 KB | 343 KB | **96 KB** |
| `v23-core.js` | 99,958 B (99.96 % of budget) | same | **≈51 KB** |
| Inline `<script>` blocks / CSP | 10 / `unsafe-inline` | same | **0 / `script-src 'self'`** |
| Transfer (first load) | 660 KB | 665 KB | 637 KB |
| Console errors, failed requests | 0 / 0 | 0 / 0 | 0 / 0 (44 actions, 48 states) |
| axe serious/critical | 0 in 7 states | 0 in 7 states | **0 in 48 states** (3 real defects found and fixed) |
| French residue per locale (deep crawl) | 31–74 | — | **8** (Playbook body, documented exception) |
| Animations | not tested | — | launch ≈1.95 s, 30 animations, panel `vekPanelEnter`; 0 with reduced motion |

## 14. Agents and skills

- `vekaid-app` contained no `.claude/` agents or skills. A session opened at this repository's root does **not** see the six `lab-*` agents (they live in `claude-codex-lab`, not accessible from this session): the limitation is still present.
- Not duplicated here. Added one repository skill, `.claude/skills/vekaid-verify`, which runs the exact verification battery of this mission. **Detection verified:** after this session's worker restarted on the merged code, `vekaid-verify` appeared in the session's list of available skills. Invocation by another agent not yet observed.

## 15. Daily briefing

- Freshness: an edition is current only on its publication day in Europe/Paris (the reference day of `briefing-freshness.yml`) and for at most 24 h, so every viewer gets the same verdict whatever their time zone; the "new edition" button and Guardian's warning use the same rule (unit-tested in 5 time zones). Before: yesterday's edition showed "Synchronisée" until 24 h had passed.
- Sources: the 3 items of the 29/11 edition link to the VulnCheck listing page, not to each advisory. Guardian now reports this as a **warning**. Not corrected: no verified per-advisory URL was available from this session, and none was invented. Owner of the daily automation should emit per-item primary URLs.

## 16. Scores after round 2 (same grid, self-assessed)

| Criterion | Max | Start | Round 1 | Round 2 | Basis |
|---|---|---|---|---|---|
| Design | 15 | 13 | 13 | 13 | Identity unchanged (pixel checks); contrast fix only |
| UX | 15 | 11 | 13 | 14 | CLS now "good"; honest freshness; app starts from cache on a hanging network (lie-fi tests, CI-measured ≈4.1 s) |
| Features | 20 | 16 | 17 | 17 | 44 actions error-free; no backend features added |
| Security | 15 | 12 | 13 | 14 | Inline scripts forbidden and gated; `style-src 'unsafe-inline'`, no `frame-ancestors`, no pentest remain |
| Performance | 10 | 7 | 8 | 9 | CLS < 0.1, HTML −72 %; no field data / Lighthouse |
| Code quality | 10 | 6 | 7 | 8 | Core halved, scripts extracted; `shell/legacy-workspace.js` (82 KB) and ≈68 KB of inline CSS in 17 `<style>` blocks remain |
| A11y & l10n | 5 | 4 | 4 | 4 | 48 states clean; 142 + 45 machine-translation defects measured, not fixed |
| Traceability | 5 | 4 | 5 | 5 | Failing-first tests, evidence files, reviews |
| Autonomy | 5 | 4 | 4 | 4 | Ecosystem repos, Codex and iPhone not reachable |
| **Total** | 100 | **77** | **84** | **88** | **95 not reached** |

**Version:** still 23.50.1. The changes are substantial for security and maintainability but the grid does not support a "major" V24.0 claim; a minor bump (23.51.0) is the owner's decision.

## 17. What would move the score toward 95 (measured gaps)
1. Physical iPhone / installed PWA run of §7 (UX, autonomy).
2. Native-speaker pass on the 142 brand and 45 `main` translation defects (l10n).
3. Move the 17 inline `<style>` blocks into stylesheets, then drop `style-src 'unsafe-inline'` and the early-layout copy (security, code quality).
4. Split `shell/legacy-workspace.js` by view (code quality).
5. Per-item primary sources in the daily briefing automation (features, owned by the briefing workflow).

## 18. Post-deployment finding (round 2)

The live check of #123 showed "Édition ancienne" in French in ja and ar. The runtime crawl had missed it because the status line contains a localised date, so it never equals the French rendering. A static inventory of every literal `translateLabel('…')` key (21 keys) found 2 real gaps in all 15 locales ("Édition ancienne", "Aucune commande trouvée"); both added, and `tests/translate-literals.cjs` now fails the Quality Gate on any such gap. Lesson for the Workflow Universel: combine the runtime crawl with a static key inventory; neither alone is complete.

## 19. Root cause of the intermittent offline-start failure

The diagnostic added to `tests/pwa-migration.cjs` reported the only pending request when CI hung: the navigation itself. The service worker served navigations and app assets network-first **without a timeout**; when the network hangs instead of failing (Chromium 141 offline emulation in CI, and real "lie-fi" connections on phones), the app never started. Fix: network-first with a 4 s timeout, then the cached copy, while the request keeps refreshing the cache. The timer covers the whole body (independent review found that headers followed by a stalled body still hung). Two deterministic lie-fi cases in the test server — no answer at all, and headers then a stalled body — fail with the previous worker (timeout) and pass with the fix (cached shell in ≈4.1 s, also measured in CI with Chromium 141).

## 20. Status at the end of round 2 (2026-11-30)

- `main` = `e017510`, deployed and verified (30 files byte-identical, live Chromium fr/ja/ar without error or CSP violation). Version still 23.50.1.
- Merged in round 2: #122, #123, #124, #125 — each with CI green on the exact merged SHA, an independent review for every code change, and a post-deployment check.
- Each post-deployment check found something the pre-merge checks had not (untranslated status labels, "edition" translated as "to edit", an intermittent offline hang whose root cause was a missing network timeout). Lesson: keep verifying the live site after every merge; it is a test layer of its own.
- Score 88/100 (self-assessed). Remaining gaps are those of §17; none can be closed honestly without the physical iPhone run or a native-speaker review.

---

# Cycle 3 (2026-11-30) — world briefing on demand

Owner validation of cycle 2 (#122–#126, 88/100). Reference read: `docs/engineering/PROJECT-APPLICATION-PROTOCOLS.md` (Vekaid-AI-Ecosystem, branch `engineering/universal-knowledge-intake`). Rules applied: resilience tests (network failure, timeout, 503/403, double submission, recovery); real loading/error/offline/stale states; no simulated data; Guardian without duplicates; independent review before merge.

## 21. Audit before change
- Publication so far: PRs from an agent session (#113, 29/11) plus `translate-news.yml` on push. No 7 h automation exists in this repository or in this account's scheduled tasks; it runs elsewhere and is left untouched.
- `main` unprotected, public user-owned repository, Actions free. A GitHub token cannot live in the frontend, so a server-side token exists only inside Actions.
- The 29/11 edition used one generic listing URL for its three items (fails `briefing-integrity.yml`'s unique-URL rule); Arabic translations contained `&quot;`.

## 22. Delivered (PR #128, merged `a150d7e`)
Gateway: button → prefilled GitHub issue confirmed by the owner → `briefing-refresh.yml` (owner gate, gated concurrency, 20-min cooldown) → research (CISA KEV, GitHub Advisory Database) → link verification → 6 pedagogical sections from source fields and a CWE glossary → 15 translations → validation → `briefing-live` data branch → the app follows the real job/step states and renders the new edition without reload. Details and limits: `docs/BRIEFING-ON-DEMAND.md`.

Independent review: no blocking finding; 4 confirmed bugs fixed before merge (push script could report success without publishing; tracking exceeded the 60/h API quota; another user's issue could cancel the owner's queued request; wrong fixed version for multi-branch advisories) plus a design fix (a second refresh keeps the previous important items).

## 23. Real end-to-end test (evidence in `docs/evidence/v24-mission/`)
- Issue #130 (owner) → run 46509596409: request → research (17 KEV candidates, 100 GitHub advisories, 96 h window) → verification (5 items kept, 5 dropped for domain balance) → 15 translation jobs → publication → result. **≈ 5 min, success.** Issue commented and closed automatically. `refresh-status.json`: `published`, 5 items.
- Public site: all served files identical to `main`; Chromium on the live URL shows « Édition du 30/11/2026 20:46:17 · Synchronisée », the button and the 5 new items, in French and Japanese, without error or CSP violation.
- The live check found machine-translation errors in the new items (« gravité » → ja 重力 "gravity", « composer » → 作曲 "music composition") and a repeated vendor (« TYPO3 TYPO3 CMS »). Fixed at the source in the follow-up PR, guarded by a test.

## 24. Score after cycle 3 (self-assessed, same grid)
| Criterion | Max | Cycle 2 | Cycle 3 | Basis |
|---|---|---|---|---|
| Features | 20 | 17 | 18 | Real on-demand research, verified end to end in production |
| Others | 80 | 71 | 71 | Unchanged |
| **Total** | 100 | **88** | **89** | 95 not reached; still requires the iPhone run, native-speaker review and inline-CSS removal |

Version still 23.50.1 (owner decision).
