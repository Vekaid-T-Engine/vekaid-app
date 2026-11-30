---
name: vekaid-verify
description: Run VEKAID's full local verification (static gate, unit, localization, browser regressions, PWA migration, accessibility sweep, animations) and report pass/fail with evidence. Use before opening or merging a VEKAID PR, after any change to index.html, shell/, v23-*.js, locales/ or service-worker.js, or when asked to verify, audit or regression-test VEKAID.
---

# VEKAID verification

Run from the repository root. Report each line as PASS / FAIL with the last output line; never summarise a failure as a pass, never skip a failing test.

## 1. Static and unit checks (Node only)
```bash
for t in tests/*.cjs; do case $t in *test.cjs|*webkit*|*accessibility-browser*|*navigation-history*|*pwa-migration*|*functional-sweep*|*animations*) continue;; esac; node "$t" >/dev/null 2>&1 && echo "PASS $t" || echo "FAIL $t"; done
node --test tests/*.test.cjs
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -p 'test_*.py'
```
Quality Gate python steps: extract them from `.github/workflows/quality-gate.yml` with PyYAML and run each with `python3 -c` (CSP must stay `script-src 'self'`, no inline `<script>`).

## 2. Browser regressions (Playwright + Chromium, axe-core 4.11.0)
Install only if missing (`npm install --no-save playwright@1.56.1 axe-core@4.11.0`); in Claude Code cloud sessions Chromium is preinstalled — do not run `playwright install`.
```bash
node tests/accessibility-browser.cjs   # axe on 7 states
node tests/navigation-history.cjs      # back gesture, import protection, CLS < 0.15
node tests/pwa-migration.cjs           # SW update keeps data, offline start
node tests/functional-sweep.cjs        # every action: errors, CSP, overflow, axe
node tests/animations.cjs              # animations really run; none with reduced motion
```
WebKit evidence comes from CI (`webkit-visual.yml`). A real iPhone is never verified by these commands: say so.

## 3. Release rules
- Any change to cached files needs a new `CACHE` name in `service-worker.js`.
- New visible French text needs entries in every `locales/*.json` `ui` map (and `localization-required.json` when it is a heading or action).
- After merge, verify the public deployment: files on https://vekaid-t-engine.github.io/vekaid-app/ byte-identical to `main`, and a Chromium run with no console error or CSP violation.
