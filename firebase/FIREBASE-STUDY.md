# Firebase Spark for VEKAID accounts and sync: study and isolated tests

Owner authorization of 7 December 2026: deep study and **isolated** tests of Firebase Spark, no paid plan, no billing,
no provider account or production infrastructure before the prerequisites and the owner's validation.

**Nothing was created at Google.** The tests use the local Firestore emulator with a `demo-` project, which needs
no account and reaches no Google service.

**The emulator is not production proof** (owner, 7 December, after Dot's audit). A PASS on the emulator shows what the
rules *text* allows and refuses. It does not show:
- that the same rules are deployed on a real project;
- real Firebase Auth tokens (Google, Apple, GitHub) and their `uid`;
- quotas, latency, offline behaviour and conflict handling on devices;
- data location, availability, or real synchronisation between two devices.

Every "PASS (emulator)" below stays **UNVERIFIED in production** until a real Spark project, approved by the owner,
passes the same tests plus a two-device sync test.

## 1. What was tested (7 December 2026)

`firebase/firestore.rules`, a rules candidate:
- deny by default;
- each signed-in user reads and writes only `users/{their uid}`, `missions`, `academy`, `integrations`;
- no account enumeration;
- guests stay local: anonymous accounts are refused;
- strict field lists, types and sizes;
- server timestamp on every write;
- account deletion by the owner of the data.

`firebase/rules.test.mjs`, on `cloud-firestore-emulator-v1.19.8.jar` (SHA-256 `9d43599e…5e3382d`):

| Test | Result |
|---|---|
| A user creates and reads their profile; a client timestamp is refused | PASS |
| **Isolation**: user B can neither read, list, write nor delete user A's documents | PASS |
| No enumeration of `users`; signed-out and anonymous users get nothing | PASS |
| Shapes and sizes: unknown profile, unknown language, extra field (`role`), empty or 201-character title, score 101 refused | PASS |
| No credential stored: `token`, `refreshToken` refused; an unknown integration refused | PASS |
| Idempotence: replaying the same operation ID leaves one mission | PASS |
| Account deletion by its owner | PASS |
| Everything outside `users/{uid}` is closed | PASS |

**Result: 8/8 PASS.** Tools used: firebase-tools 14.27.0, @firebase/rules-unit-testing 5.0.2, firebase 12.19.0, Node 22.

Re-run: `cd firebase && npm ci && npm test`.

**Mutation checks**, to see whether the tests actually catch a broken rule:
- **Ownership:** replacing the owner check by "any signed-in user" makes the isolation test fail (7/8). The isolation test does its job.
- **Forbidden-key list:** removing `token` from that list leaves 8/8. The strict field lists (`hasOnly`) already refuse such keys, so that list is a second barrier that no test can isolate. It is not claimed as tested.

**Not tested here:**
- real sign-in with Google, Apple or GitHub;
- performance;
- quotas on a real project;
- the iOS SDK in the app.

All of these need a real Firebase project, which is the owner's decision (§5).

## 2. Requirements checked

| Point | Finding | Source / status |
|---|---|---|
| Quotas (Spark) | About 50,000 reads and 20,000 writes per day, 1 GiB stored, 10 GiB/month outbound. Phone authentication is not free; email link limited to 5 per day | [Firebase pricing plans](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans), to re-check on the day |
| What happens past a quota | On Spark, the service is limited for the rest of the day (errors). No bill without Blaze. **Commercial risk**: an outage at the daily peak once the app has users | Pricing page |
| Firestore rules security | Isolation, shapes, deletion tested on the emulator | §1, PASS (emulator) ; production UNVERIFIED |
| User isolation | Rules + **only** `users/{uid}` paths in the app | PASS (emulator) ; production UNVERIFIED |
| Privacy | Google is a new processor; Firebase SDKs in the app; the Privacy Manifest and App Store declarations must list them. **No Analytics, no Crashlytics, no advertising ID** in this design | To validate (owner, privacy policy) |
| Data location | Chosen once, when the database is created, then **impossible to change**. Europe recommended (`eur3`: Belgium and Netherlands, or a single `europe-west` region). Whether `eur3` is available on Spark is not confirmed | [Locations](https://firebase.google.com/docs/firestore/locations) |
| Account management | Firebase Auth: Google (free); Apple via Firebase (**needs the paid Apple Developer Program** for the Services ID and key); GitHub (an OAuth App whose secret stays in the Firebase console, never in the app) | See `ACCOUNTS-ARCHITECTURE-DECISION.md` §2 |
| Export and deletion | Per-user export done by the app (JSON, as today); deletion of `users/{uid}` + Auth account | Rules tested; app code to be written |
| Backups | **Managed export/import and scheduled backups require Blaze.** On Spark, the safety net is the app's local copy + the user's JSON export. No server-side backup | [Backups](https://firebase.google.com/docs/firestore/backups), [export/import](https://firebase.google.com/docs/firestore/manage-data/export-import.md.txt) |
| Portability | Documents are simple and mirror the local model; leaving = per-user export, then import elsewhere | Design |
| Web, iOS, Android | Official SDKs for all three; the same rules apply everywhere | — |
| Growth costs | Paying usage requires Blaze, so billing would have to be activated. **Not authorized.** Without Blaze, growth is capped by the daily quotas | Owner decision before commercialization |

## 3. Comparison with what we already have

| Component | Accounts | Sync | Backups | Cost | Verdict |
|---|---|---|---|---|---|
| Local storage + JSON export (today) | No | No | Manual export | 0 € | Stays the offline base in every option |
| **Firebase Spark** | Google, GitHub; Apple after the Developer Program | Yes, real time, offline cache | **None server-side** on Spark | 0 € under quotas | Best fit for a first account and sync lot |
| CloudKit | Device iCloud account | Yes, Apple only | Apple | Needs the paid Developer Program | iPhone complement later; no Web or Android |
| Render Free + Neon (studied for LEA) + our own API | To build | To build | Our `lea_backup.py` approach | 0 € | Much more to secure and maintain; cold starts |
| GitHub Pages (static) | — | — | — | 0 € | Public content only (briefing), not personal data |

## 4. Proposed architecture (summary)

1. **Local first, unchanged.** The app works without an account.
2. An account is a VEKAID `accountID` with **provider links** (Google now, GitHub, Apple later). See `NativeAccounts.swift`: model and tests, not wired to storage yet.
3. At first sign-in, local data is **copied**, checked by counts and fingerprints, then linked. The original is kept until confirmed.
4. Sync of missions, progress, profile and goals through the paths of §1, with idempotent operation IDs.
5. Tokens stay in the device's Keychain, never in Firestore. The rules refuse them.

## 5. Prerequisites before any real project (owner's decision)

1. Agree to Google as a processor, and to the location (Europe), **which cannot be changed afterwards**.
2. Create the Firebase project **on Spark, without linking a billing account**.
3. Enable Google sign-in; GitHub sign-in if wanted, with an OAuth App distinct from the GitHub App.
4. Deploy `firestore.rules`, then re-run the same tests against a test project before any real user.
5. Write the privacy policy, the account deletion flow and the Privacy Manifest.
6. Decide how the app behaves if a quota is reached: it stays usable offline and says so plainly.
