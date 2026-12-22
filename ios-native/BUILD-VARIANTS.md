# VEKAID: commercial build and owner space from the same codebase

Owner decision of 7 December 2026. The commercial product and the internal infrastructure must be really separate. The current "VEKAID internal space" setting is temporary. Internal resources must not ship in commercial builds when they are not needed. Hiding something on screen is not a security mechanism. No new independent project.

**Status (7 December, after Dot's independent audit): step 1 implemented, data only. CI result pending.**

What is done:
- The 3 internal resources moved with `git mv` to a separate package target, `VEKAIDInternalResources` (`Sources/VEKAIDInternalResources/Resources/`).
- Only the new app target `VEKAIDInternal` (bundle `com.vekaid.app.internal`, display name "VEKAID Interne", flag `VEKAID_INTERNAL`) links it. At launch it installs the resource locator (`NativeInternalResources.install`).
- In the commercial app `VEKAID`, the locator is not installed:
  - `NativeInternalSpace.isAvailable` is false;
  - the internal rows, search results, work board and the Profile setting do not exist, **whatever the stored or injected preference**;
  - the four Studio cards open the **user's own projects** of each kind (`NativeClientStudioView`), never the owner's catalogue (owner decision, 7 December).
- Studio stays in the internal app, and Release & Discover stays in both: nothing is removed.
- **Owner decision (7 December):** keep the commercial value of Studio, adapted to each user's projects and data; keep the original cards in VEKAID Interne; show nothing fictitious or non-operational in the commercial app. Done as described in §6.

Proof added:
- `native-ios-build.yml`: fails if `VEKAID.app` contains one of the 3 files or a `VEKAIDInternalResources` bundle; the same search must find the 3 files in `VEKAIDInternal.app` (control).
- `Tests/check-ipa-brand.py` (IPA workflow): same exclusion on the real commercial IPA. Checked here on two synthetic IPAs (one clean, accepted; one with `work-board-web.json`, refused).
- UI test `NativeCommercialBuildJourneyTests`: commercial app launched with `-vekaid.native.internalSpace.v1 YES`; no internal row, route, search result, board or setting.
- The internal UI tests run unchanged on the `VEKAIDInternal` scheme (`UITests/Internal/`).
- Unit tests: `testTheCommercialAppHasNoOwnerSpaceWhateverThePreference`, `testTheInternalAppFindsTheOwnerSpaceData`.

What is **not** done yet (steps 2 to 5 below):
- The 23 internal **source files** are still compiled into the commercial binary. Their code and strings are present; only their data is not. The string check of §3.1 is therefore not active yet.
- `NativeInternalSpace` and the setting remain in the core; they are now inert without the data.

### Access audit of the internal code still in the commercial binary (7 December, owner request)

| Question | Finding | Proof |
|---|---|---|
| Can a user reach an internal screen? | **No.** The app declares no URL scheme, no universal link, no user activity and no App Intent. The internal screens are reached only through Home rows, the palette, onboarding and Veille routes. All four require `NativeInternalSpace.isOn`, which is false when the internal data is not installed. **Added as defence in depth:** `runPendingCommand`, the Home destination, the onboarding "agents" goal and the Veille `navigationDestination` refuse an internal command or route even if one is requested | `NativeInternalSpaceTests.testTheCommercialAppHasNoOwnerSpaceWhateverThePreference` (every internal command and route refused, client routes kept); UI test `NativeCommercialBuildJourneyTests` with the preference injected |
| Can it read the owner's data? | **No.** The three data files are not in the app (CI exclusion check). The loaders throw | Same unit test; CI step "Prove the commercial app carries no owner-space data" |
| Does the code hold a secret? | **No.** No token, key or password in the 23 files. It holds public addresses: the public `vekaid-app` repository, its workflows, `chatgpt.com/schedules`, and the address of the **private** ecosystem repository. That address is a link only; GitHub refuses it without the owner's sign-in | `grep` of the 23 files (7 December) |
| What remains visible to someone who unpacks the IPA? | The **code and strings** of the internal screens: names such as "VEKAID Guardian", repository names. No data, no secret, no access | Removing them is steps 2 to 5 below. It is a refactor with no loss of function, but each step needs a CI run of over 2 hours, so it is proposed for the next lot |

Hiding is still not the security mechanism: the access refusal holds because the data is absent and every entry point checks `isAvailable`. The display setting is not what protects.

## 1. What is internal today (inventory of 7 December)

The categories follow the owner directive:
- **B**: the VEKAID team's internal tools;
- **C**: the owner's own projects and data.

| Area | Files | Bundled resources | Category |
|---|---|---|---|
| Guardian | `GuardianAudits.swift`, `GuardianAuditsView.swift`, `GuardianLocalAnalysis.swift` | — | B |
| Projects and agents (ecosystem) | `NativeEcosystemCatalog.swift`, `NativeEcosystemCopy.swift`, `NativeEcosystemView.swift` | `EcosystemResources/ecosystem-web-baseline.json` (the owner's projects, folders, branches) | C |
| Work board | `NativeWorkBoard*.swift` (3) | `EcosystemResources/work-board-web.json` (the owner's PRs) | C |
| GitHub workspace snapshot | `NativeGitHubSnapshot*.swift` (3) | — (owner import) | C |
| Claude observations, AI availability | `NativeClaudeObservations*.swift` (3), `NativeManualAvailability*.swift` (3) | — | B |
| Security evidence of the Web build | `NativeSecurityEvidence*.swift` (3) | — | B |
| Engineering playbook (Prompt Master) | `NativePublicPlaybook*.swift` (2) | `EcosystemResources/playbook-public.json` | B |
| Studio cards | `NativeStudioView` in `NativeReleaseView.swift` | uses the ecosystem catalogue | C (§4) |

In total there are 23 source files and 3 resources. They are referenced from these views:
- `RootView`;
- `NativeIntelligenceHub`;
- `NativeReleaseView` (Studio);
- the views of the areas themselves.

## 2. Target architecture

**One repository, one Swift package, two library targets, two app targets.**

```
Package VEKAIDNative
├── target VEKAIDNative     (commercial core: Home, Work, Academy, Veille, Profile, accounts, GitHub App)
│     defines protocol InternalSpaceProvider { rows for Home / Veille / Work / search }
└── target VEKAIDInternal   (depends on VEKAIDNative; the 23 files + EcosystemResources)
      implements InternalSpaceProvider

project.yml
├── app VEKAID            bundle com.vekaid.app           links VEKAIDNative only
└── app VEKAID Internal   bundle com.vekaid.app.internal  links VEKAIDNative + VEKAIDInternal
                          SWIFT_ACTIVE_COMPILATION_CONDITIONS += VEKAID_INTERNAL
```

How it works:
- The core never imports `VEKAIDInternal`.
- The internal app passes its provider to `RootView` at launch. The commercial app passes `nil`. With `nil`:
  - the rows do not exist;
  - their strings and resources are not in the binary;
  - the "internal space" setting disappears.
- The two apps have different bundle IDs, so both can be installed on the owner's iPhone side by side, each with its own data.
- The same CI builds both. Commercial builds and App Store submissions use only `VEKAID`.

## 3. Proof that it is separate (tests to add with the implementation)

1. **Exclusion test on the commercial IPA.** After the build, a script unzips the `.app` and fails on any of these:
   - `ecosystem-web-baseline.json`, `work-board-web.json`, `playbook-public.json`;
   - a `VEKAIDInternal` bundle;
   - the strings `VEKAID Guardian`, `Vekaid Control Center` or `Claude × Codex Lab` in the binary.
2. **Compile-time test.** The commercial target must build with `VEKAIDInternal` absent. A CI job builds it alone.
3. **UI test on the commercial app.** None of the internal rows exists, and the internal-space setting does not exist either.
4. **UI test on the internal app.** The existing internal tests run there, unchanged, without the launch argument.

## 4. Security, honestly

- **Separate builds remove the data from the product.** They do not protect it. Anything bundled in the internal app is readable by whoever holds that IPA. The internal IPA is therefore distributed only to the owner, by sideload, never through the App Store or a public link.
- **Truly private data should not be bundled at all**, even in the internal build. This covers private workspace exports and agent logs. It is loaded at run time from an owner-only source with the owner's own credentials. Today it is imported from files by the owner, which stays acceptable.
- The current setting remains what it says it is: display only.

## 5. Migration plan (one lot, after validation)

1. Create `VEKAIDInternal`, move the 23 files and 3 resources with `git mv`, so history is kept.
2. Introduce `InternalSpaceProvider` and replace each `if internalSpace { … }` with `provider?.rows(…)`.
3. Add the two app targets and schemes in `project.yml`, and the exclusion check (§3) to the IPA workflow.
4. Move the internal UI tests to the internal scheme and remove their `-vekaid.native.internalSpace.v1` argument. Their assertions stay unchanged.
5. Remove `NativeInternalSpace` from the commercial core.

Risks:
- **SwiftPM resource bundles:** each target gets its own bundle, and `Bundle.module` changes for the moved files. This is covered by moving the resources together with the files.
- **CI time:** two app builds. The UI suites can be split between them.

## 6. Studio and Release & Discover (audit of 7 December)

| Element | What it really is | Client value | Category | Proposal (owner validation) |
|---|---|---|---|---|
| Studio: Image Studio, AI Video Factory, Shortform Studio, Voice | Four cards that open the **owner's project catalogue**, filtered on his projects of those names | None today: a client sees Kevin's projects, not their own tools | **C** (owner's projects) | Move to the owner space. **Later option:** a client "Studio" built on the user's own projects and goals (missions tagged image, video, voice), with no catalogue of Kevin's |
| Release & Discover | A 14-step publishing checklist covering build, security, deployment, SEO, accessibility, performance, links and evidence. Local, with JSON export/import, 16 languages | **Real** for developer, IT and student profiles who publish a site or an app | **A** (client) | Keep for clients. Personalize it: one checklist per project or mission of the user, suggested by profile (developer, IT pro, student) |
| Web checklist import (`Import Web`) | Import of the Web checklist v23 | Continuity for former Web users | A | Keep |
| Release entry inside Studio | Navigation | — | — | Make it reachable from Work directly, as it already is |

No removal has been made.

**Implemented after the owner's decision (7 December):**
- **Internal app:** the four original cards, unchanged, on the owner's catalogue.
- **Commercial app:** the same four cards (Image Studio, AI Video Factory, Shortform Studio, voice). Each one opens the user's own projects of that kind, with a count, and creates a new one with the mission editor.
- **What a project is:** a real mission tagged with the kind (`Mission.studio`, optional, compatible with older data). It is stored in the user's space with their other missions, and RootView is the only writer.
- **What it is not:** no image, video or voice generation, no network service. The cards organize the user's projects (briefs, objectives, acceptance, evidence) and nothing more is claimed.
- **Limit:** a project exported to VEKAID Web does not carry its Studio kind there.
- **Tests:**
  - unit tests in `NativeClientStudioTests`;
  - UI test `NativeClientStudioJourneyTests` (creation, isolation between kinds, persistence after relaunch);
  - commercial assertions updated in `ProductJourneyTests` and `NativeReleaseLocaleJourneyTests`: the cards exist and the catalogue does not.
