# VEKAID Native · Handoff for the next agent (Claude, Dot, ChatGPT)

Updated 15 December 2026. Source of truth: the git history and the pull requests below. This file only points to them.

## Where things are

| Track | Branch | PR | Last known good |
|---|---|---|---|
| iOS (cumulative) | `claude/vekaid-v24-autonomous-engineering-qn3ffn` | #177 (stacked on #176 → #175 → #174) | **90179ee** (email / GitHub accounts, P0). `build` (iOS 18) **fully green**: 275 package tests, 50 UI journeys, 15 internal journeys, video evidence. Appetize ZIP: artifact `VEKAID-iOS26-Native-Simulator` 16834107291 of run 49441669583, SHA-256 `f2e2b04c…d888`, tree `ff2ef9b` = 90179ee. `sdk26` was stopped at 120 min by a degraded runner ("Timed out while evaluating UI query"); the job was re-run once |
| Android (Kotlin / Compose / Material 3) | `claude/vekaid-android-native` | #179 | 3562013: green Linux CI, APK, AAB, Pixel 6 screenshots (fr / ar / zh) |
| Workflow lessons | Vekaid-AI-Ecosystem `claude/vekaid-v24-autonomous-engineering-qn3ffn` | Ecosystem #79 | Addenda of 13 and 14 December |
| Mandate | Vekaid-AI-Ecosystem `chatgpt/double-store-readiness` | Ecosystem #81 | `workflow/store-readiness/` |

## Key documents (ios-native/)

- `STORE-READINESS.md`: Apple and Google rule by rule, with verdicts.
- `COMMERCIAL-PREREQUISITES.md`: what to activate, and what the owner must do.
- `DESIGN-TITANIUM-BLUE.md`: palette, elevation, ProofGate.

## Known CI facts (do not "fix" them in app code)

- `build` job: `simctl recordVideo` / `terminate` time out (12 s / 15 s) in the evidence step. The base #176 has the same problem; the tests themselves pass.
- `sdk26` job: it can hit its 120-minute limit during "Unsigned device build", which blocks the IPA.
- GitHub artifact uploads can time out: re-run only the failed job (`/actions/jobs/{id}/rerun`).
- On a PR, the Appetize archive is built from the merge commit. Check that its tree equals the head's tree (`git rev-parse <head>^{tree}`).

## Next actions, in order

1. Read the result of the single `sdk26` re-run of 90179ee (job 152192403786).
   - Next code batch: in `NativeAccountCenterView`, prepare the export before awaiting the entitlements. On the iOS 18 capture `42-Compte-Invite`, the "Export my data" link was not shown yet when the screen opened.
2. Owner (free): Firebase project and `VEKAIDFirebaseWebAPIKey`; decide on GitHub for the commercial build.
3. Owner (paid, decision): Apple Developer Program, Play Console, Premium content and prices.
4. Android parity, screen by screen. Lint backlog: `fullBackupContent`, adaptive icon, version bumps (#179 comment).
5. The 20 visual reference videos (`VEKAID_20_REFERENCES_VISUELLES.zip`, analysis boards 01–20): apply them per feature, never as copies.
