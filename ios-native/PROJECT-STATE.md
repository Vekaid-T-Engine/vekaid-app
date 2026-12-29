# VEKAID native — functional expansion handoff

Updated: 2026-12-29. Scope: native iOS product. This is a working status register, not a release approval.

## Branches and verified inputs
- IPA 69 release candidate: `candidate/native-personal-experience-20261229`, commit `bf7becfc330b39e5bf218e0979438d5d64dedfdf`. Preserve its exact revision until the owner authorizes packaging; no new expansion code has been merged into it.
- Expansion: `candidate/native-functional-expansion-20261229`, last functional commit `048859f68dfa50f88787b0346de5ddffd2e1dc2d`. Read the branch head before writing.
- Live briefing: [published status](https://github.com/Vekaid-T-Engine/vekaid-app/blob/briefing-live/refresh-status.json), recovery run [52544808611](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52544808611), publication `bb971d963eb6b91453168ef3c823e755b8481015`: 15 source articles, 15 translations per article. The exact artifact is embedded in the IPA 69 candidate.
- Translator fix on main: `9871bca9c85a00a358caa51396aef410520a308b`.

## Functional expansion: implementation without executable validation
| Proposal | What's in the expansion branch | Remaining |
|---|---|---|
| B.1 publication safety | Bounded read of exact live status, separate from existing edition/cache; display failure/no-new/published | Retry schedule, device acceptance |
| B.2 portfolio | Explicit selection, preview, offline HTML and paginated PDF exports; self-reported disclaimer; register format unchanged | Mission-linked record and draft/validation semantics, device export verification |
| B.3 Second Brain | Article capture, deterministic ID, v21 backup preserved; weekly notes, local review dates, Markdown export | Academy/mission capture, decision links, reversible deletion, localization |
| B.4 Academy | Existing SRS and catalogue preserved | Adaptive queue, durable session, evidence-based mastery, case practice |
| B.5 verified status | Local observations only, no automatic network request or authentication, no secrets in report | Observation history and freshness UI, remaining localization |
| B.6 Connect | Existing bridge, auth and revocation untouched | Session lifecycle, diagnostics, manual Windows+iPhone validation |
| E.1 progressive news | Essential / explanation / sources, technical sections selected from existing content | Standalone linked glossary, editorial quality review |
| E.2 attachments | No implementation yet | Local bounded attachments + hashes, private by default, verified import/export |
| E.3 incident notebook | Four manual incidents with guided prompts, saved audit entry; no remote action | Branching rules, evidence linkage, device testing, translations |
| E.4 career goal | Local active goal, archives, target date, 1–3 skills, evidence-aware next action | Weekly milestones and notifications if accepted, localization |
| E.5 learning thread | Explicit start, persistent stage / skip history, reopen from Home, source link | Direct lesson/mission/evidence linkage, full source retention, localization |
| E.6 search | Local in-memory search across briefing, Workspace, Academy, missions, evidence with source/date | Exact original destinations for all entries, highlighted excerpts, performance measurements, localization |
| Role playbook | Six differentiated routes on Home plus role-specific Workspace templates inherited from IPA 69 | Full role-driven ordering, priorities and cross-module acceptance |

## Verification status
Source changes were committed in four small lots and selected files read back against their submitted contents. No Swift compiler is installed in this execution environment. No simulator, full regression suite, device run, or IPA compilation was launched. Do not mark new functionality as executable or device-validated. New UI strings are partially FR/EN only; briefing and portfolio core labels have 16 language rows but still need language review.

## Working rules and next action
Budget additional 0 EUR; native SwiftUI, no WebView/PWA, owner uses Windows+iPhone. Preserve identity Graphite/Liquid Silver/Titanium Blue, existing user data and all historical schema decoders. Do not touch IPA 69 candidate, main, briefing-live, Guardian, Harness or other missions when working on expansion. Never disable checks or publish credentials. Start separate branches from the current expansion head, with explicit file scope. No simulator or repeated tests; any new execution requires owner's agreement. Keep old data importable, don't claim skills verified from self-reported text or attachment hashes. Record evidence with commit SHA and limitations. Merge only after conflict review and owner agreement.

Primary pending work for a complementary agent: Academy adaptivity (B.4), evidence attachments (E.2), Connect (B.6; no protocol change without review), plus targeted review of expansion compile risks and missing localization. Leave already implemented modules intact; propose patches separately when necessary. See `ARCHITECTURE.md`, `DESIGN-TITANIUM-BLUE.md`, `ACCOUNTS-ARCHITECTURE-DECISION.md`, `APP-STORE-READINESS.md`, `RECETTE-AUTH-P0.md`, and GitHub issue #164 for existing decisions.
