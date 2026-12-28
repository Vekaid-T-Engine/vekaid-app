# VEKAID Native · Double store readiness (App Store and Google Play)

Mandate: `Vekaid-AI-Ecosystem/workflow/store-readiness/` (PR #81, commit b91f526): `PROMPT_CLAUDE.md`, `CHECKLIST_STORES.md`, `REFERENCES.md`, plus the ZIP `VEKAID_REFERENCES_APPSTORE_PLAYSTORE.zip`.

Texts read at the source on 14 December 2026:

- App Review Guidelines, last updated **16 October 2026** (sections 1 to 5).
- HIG *Color* and *Dark Mode*.

Every Google line marked "to re-read" has to be re-read in Play Console at submission time. Store approval is never guaranteed. No PASS is given on the mere presence of code.

**Verdicts:**

- **PASS:** proved by a test or a real capture at the commit given.
- **FAIL:** a gap to fix.
- **BLOCKED:** depends on an owner decision or a paid account.
- **UNVERIFIED:** not proved yet.
- **N/A:** does not apply, with the reason.

## 1. Apple (iOS)

| ID | Rule (source) | Applies | Evidence | Verdict | Owner / next step |
|---|---|---|---|---|---|
| A01-a | 2.1(a) No placeholder or temporary content | Yes | Screens show real content or explicit "not enabled" states. Premium content is still "to be defined before release" | **FAIL for submission** (fine for testing) | Kevin: define Premium's recurring value; remove the testing mention before submission |
| A01-b | 2.1(a) Tested on a device, no crash | Yes | Simulator only: 268 package tests and 50 + 15 UI journeys pass (iOS 18, 719b18a; iOS 26, 4f4fa9e) | UNVERIFIED (device) | Kevin: physical recipe of the signed IPA |
| A01-c | 2.1(a) Demo account and backend running | When a login exists | No backend; accounts are local to the device | N/A for now | Revisit when sync arrives |
| A01-d | 2.1(b) In-app purchases complete and visible to the reviewer | Yes (StoreKit 2) | `NativeSubscriptionStoreKitTests` (local purchase); captures 43 (iOS 18 / iOS 26) | **BLOCKED** | Paid Apple Developer Program, products in App Store Connect |
| A02 | 2.3 Honest metadata, real captures | Yes | Captures come from real runs only (`export-simulator-evidence.py`) | UNVERIFIED | Store sheet to write, captures at the required sizes |
| A03 | Reviewer notes and demo account | Depends on login | No remote login | N/A | — |
| A04 | SDK and Xcode required at submission (iOS 26 SDK) | Yes | `sdk26` job: Xcode 26.3, `DTSDKName` checked, 50/50 UI journeys (4f4fa9e) | PASS (simulator) | Re-check on the submission date |
| A05 | Privacy manifest, required-reason APIs, third-party SDKs | Yes | `App/PrivacyInfo.xcprivacy` (UserDefaults CA92.1, systemUptime 35F9.1, file attributes C617.1); no third-party SDK (Google sign-in without SDK) | PASS (declared) | Re-check after every new API |
| A06-a | 4.8 Equivalent login option when Google signs in | Yes, once Google is enabled | Apple and Google are enabled together; Apple's own button is in place | **BLOCKED** | Developer Program (entitlement) and real Google device validation |
| A06-b | 5.1.1(v) Use without an account | Yes | Guest mode, every feature (`NativeOnboardingJourneyTests`, `NativeCommercialExperienceJourneyTests`) | PASS | — |
| A06-c | 5.1.1(v) Account deletion in the app | Yes | Deletion with confirmation; removes only that account's keys, files and keychain items (`NativeCommerceTests.testDeletingAnAccount…`) | PASS (on device). Server-side Apple revocation: BLOCKED | Backend function (cost decision) |
| A06-d | 5.1.1(v) Revoke credentials | Yes | A revoked Apple credential closes the account at launch and in the account centre (`NativeAccountMaintenance`, test) | PASS (logic); UNVERIFIED (real Apple account) | Requires the entitlement |
| A06-e | 5.1.1 Data access and export | Yes | Export of the active space as JSON, never tokens and never another space (`testExportHoldsOnlyTheActiveSpaceAndNeverTokens`) | PASS (logic) — this commit | — |
| A07-a | 3.1.1 IAP to unlock features, restore | Yes | StoreKit 2, `AppStore.sync`, verified entitlements | PASS (test environment) | — |
| A07-b | 3.1.2(a) Ongoing value, ≥ 7 days, available on all the user's devices | Yes | Monthly and yearly; entitlements follow the Apple ID. **Value not defined** | **BLOCKED** | Kevin: Premium content |
| A07-c | 3.1.2 Terms, price and period from the store, management | Yes | Renewal terms shown; `displayPrice`; `manageSubscriptionsSheet` | PASS (capture 43) | Public URLs (A09-d) |
| A08 | Signature, App Store Connect, export compliance | Yes | `ITSAppUsesNonExemptEncryption = NO`; unsigned IPA only | **BLOCKED** | Developer Program |
| A09-a | HIG onboarding, navigation, dock | Yes | Captures 22/40, `NativeDockDragJourneyTests` (iOS 18 and iOS 26) | PASS | Kevin: visual recipe |
| A09-b | HIG Color / Dark Mode, contrast, elevation | Yes | `VEKAIDColorTokenTests` (WCAG 1.4.3 / 1.4.6, monotonic elevation); sheets `evidence/elevation/` and `evidence/titanium-blue/` | PASS | — |
| A09-c | Reduce Motion / Transparency, Dynamic Type, VoiceOver | Yes | Journeys under Reduce Motion; capture 29 (large text); opaque fallbacks in code | PASS (motion, text); UNVERIFIED (transparency, no capture) | Add a Reduce Transparency capture |
| A09-d | Public support and privacy URLs | Yes | `VEKAIDSupportURL`, `VEKAIDPrivacyPolicyURL`: https only, never invented | **BLOCKED** | Kevin: publish both pages |
| A09-e | Single search | Yes | One search system: the toolbar magnifier and the Home field both open the same global search (`commandSearch`, `RootView.swift` lines 230 and 302); Work keeps its own mission filter (`.searchable`), scoped to the list | PASS | Kevin: decide whether Home keeps two entry points |

## 2. Google (Android, branch `claude/vekaid-android-native`)

| ID | Rule (source) | Applies | Evidence | Verdict | Owner / next step |
|---|---|---|---|---|---|
| G01 | Developer Program Policies | Yes | No permission, no tracking, no SDK, no ads | UNVERIFIED | Re-read before submission |
| G02 | Target API in force | Yes | `targetSdk = 36`, `compileSdk = 36` (75f04be, green CI) | PASS (build); level to re-check at submission | — |
| G03 | AAB, Play App Signing, 16 KB pages | Yes | Unsigned AAB produced (2.1 MB); no native code (16 KB not concerned) | PASS (AAB); signature BLOCKED | Play Console |
| G04-a | Data safety, privacy policy | Yes | Local data, no collection; no cloud backup (`data_extraction_rules.xml`) | **BLOCKED** | Play Console form, public URL |
| G04-b | In-app and **web** account deletion | Once accounts exist on Android | No account on Android yet | N/A now | Public web deletion page |
| G05 | Play Billing | When Premium exists | Not integrated; "offers unavailable on Google Play" shown | **BLOCKED** | Play Console account, products |
| G06 | App access, target audience, content rating | Yes | — | **BLOCKED** | Play Console |
| G07 | Exact store listing and captures | Yes | No Android capture yet | UNVERIFIED | Emulator captures in CI |
| G08 | 12 testers / 14 days (personal accounts) | Depends on the account | — | **BLOCKED** | Kevin: account type |
| G09-a | Material 3, edge-to-edge, system back, predictive back | Yes | Material 3 theme built from the shared tokens; surface containers follow the elevation; `enableEdgeToEdge`; BackHandler to Home; `enableOnBackInvokedCallback` | PASS (code, build) | Captures and TalkBack |
| G09-b | 16 languages, RTL, per-app language | Yes | 16 `values*` generated from the reviewed iOS copy (`--check` in CI); `locales_config.xml`; `supportsRtl` | PASS (build) | Captures in Arabic |
| G09-c | 48 dp targets, TalkBack, large fonts, tablets | Yes | Material 3 components (48 dp by default); headings marked | UNVERIFIED | Accessibility tests on an emulator |
| G-features | All VEKAID features | Yes | Only welcome, sign-in, navigation and Profile exist; other destinations show "Android version in progress" | **FAIL for submission** | Porting, screen by screen |

## 3. VEKAID standard

| ID | Control | Verdict | Evidence |
|---|---|---|---|
| C01-a | 16 languages | PASS | `NativeCommerceTests`, `ShellLocaleTests`, captures `32-Accueil-*`, Android generation `--check` |
| C01-b | Data isolated between spaces | PASS | `NativeAccountSpaceJourneyTests`, `NativeCommerceTests` (deletion, export) |
| C01-c | Offline use | PASS (iOS) | Journeys without network; StoreKit stops after 10 s |
| C01-d | Functional non-regression | PASS | 719b18a: 268 package tests, 50 UI and 15 internal journeys (iOS 18) |
| C01-e | Simulator video recording | **UNVERIFIED** | 835a907 timed out at recorder finalization. Require two playable clips from the corrected workflow |

## 4. Scores per axis

Scores are from observation and are not a validation. Kevin's human recipe decides.

| Axis | iOS | Android | Why |
|---|---|---|---|
| Identity | 8 | 6 | V, orbit and palette kept on iOS; Android has the V and tokens but not yet the orbit or custom glyphs |
| Hierarchy | 8 | 6 | Visible elevation on iOS captures; no Android capture yet |
| Motion | 8 | 4 | Historical iOS motion intact; Android motion not ported |
| Readability | 8 | 7 | WCAG contrasts measured on both platforms |
| Usage | 7 | 4 | iOS is complete; Android is limited to the shell |
| Commercial value | 6 | 3 | Premium not defined; accounts and payments blocked by external accounts |


## 5. Qualification cumulative — 28 décembre 2026 (delta de preuves, sans réexécution)

Périmètre propriétaire : lancement gratuit en premier, Premium non proposé en distribution, budget supplémentaire 0 €. Les scores historiques de la section 4 ne sont pas des scores du build actuel. Ne pas déclarer de qualification commerciale finale sur une compilation seule.

| Contrôle | Preuve exacte | Verdict au 28/12 |
|---|---|---|
| iOS archive physique arm64 | Run [52202581763](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52202581763), source `27e3a9e12028924dd4fda28638289796784961ff`, artefact `18013581891`, build 61 / 1.0.0 / iOS min 16, SDK 26.2, Xcode 26.3, bundle com.vekaid.app, IPA SHA256 `0697ba1ac9d44cfdd6ba7f86152d1e501c94719010d3d011aeefd3f3ca0047fb` | PASS compilation et intégrité, non signée ; UNVERIFIED physique |
| Manifeste confidentialité | Présent dans l'IPA exacte, ITSAppUsesNonExemptEncryption false dans Info.plist | PASS présence ; déclarations App Store à confirmer |
| Parcours gratuits et comptes | Code cumulatif build 61 : accueil différencié, Académie, missions, veille, Connexion Windows, Vek ; inspection Info.plist de l'IPA : configuration Firebase/Google et Apple absente, GitHub client présent, pas de Premium activé | Configuration de recette commerciale manquante ; aucune connexion externe réelle revendiquée |
| Pages publiques et métadonnées | Les trois fichiers `vekaid-help/{privacy,support,delete}/index.html` existent sur main ; URLs de secours dans NativeAccountCenterView ; métadonnées gratuites FR/EN dans `release/store-metadata-free.json` | PASS existence sources ; HTTPS déployé et contact privé UNVERIFIED ; fiche non soumise |
| Veille réellement publiée | `briefing-live` commit `45d4c0fa654f3f4822acbdc146450af2ccb1d005`, API iOS consultée, édition 27/12 à 14:04 Paris, 3 articles et 15 traductions par article | PASS service de données ; affichage physique et prochaine publication automatique UNVERIFIED |
| Android | [PR #179](https://github.com/Vekaid-T-Engine/vekaid-app/pull/179) fusionnée vers `claude/vekaid-v24-autonomous-engineering-qn3ffn`, commit `cdc16a353faf3b5c7be309f16d9386472cbf4be7`. Contrôles Android au SHA `35620138a0998732423b059b6689ef2ad8358584` verts, lint et artefacts APK/AAB historiques | PASS fusion de fondation ; pas main, parité fonctionnelle et preuve post-fusion non démontrées |
| Distribution commerciale | [Apple Developer Program](https://developer.apple.com/programs/), [Play Console](https://support.google.com/googleplay/android-developer/answer/6112435), [testing personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465) | BLOCKED distribution stores sans comptes requis et frais autorisés ; aucune souscription effectuée |

### Recette commerciale gratuite restante (build 61 exact)

Appliquer le rubric historique `COMMERCIAL-ACCEPTANCE.md` sans répéter les anciens tests CI. Sur appareil réel / utilisateur novice : comprendre le produit sans aide en 10 s, première action utile en 60 s, éprouver onboarding invité, choix des 6 profils et parcours distincts, création/fermeture de mission, pratique Academy et reset volontaire, Code Intelligence et fermeture clavier, veille rechargée, liaison Windows sur réseau privé, navigation et absence de chevauchement, réduction des animations, Dynamic Type, VoiceOver, RTL, isolation et export. Vérifier retour après plusieurs jours et compréhension du produit. Enregistrer succès/échec et preuve par scénario, sans inventer de scores. Pour comptes externes, qualifier séparément une archive correctement configurée et une identité de recette sacrifiable, sans accès à des secrets dans le journal. Ne pas rebâtir automatiquement l'IPA 61 pour ce document. Pour Android, porter les fonctionnalités manquantes et qualifier uniquement le delta réel ; conserver les preuves du SHA précédent.

Verdict : candidat iPhone livré pour recette personnelle, Android fondation intégrée, lancement commercial aux stores NO GO à ce stade. Les dépendances externes et les essais humains ne deviennent pas PASS par décision éditoriale. Aucun nouvel ancien test, achat ou build déclenché par cet addendum.
