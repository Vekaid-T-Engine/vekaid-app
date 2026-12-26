# VEKAID — Native design handoff, Figma optional
Owner decision, 26 December 2026: replace mandatory Figma for this project. No new tool subscription, no file recreation, no user plugin installation. Figma remains optional and its existing document is preserved. Its Starter quota is confirmed exhausted; this document does not claim Figma completion.

## Seven-stage contract
Keep all seven design controls. For design-06, use the original 45 owner-approved PNG targets (archive VEKAID-Maquettes-45-ecrans.zip), source-editable SwiftUI views and native design tokens, mapping below and actual Simulator attachments as versioned deliverables. This is the explicitly authorized alternative to Figma, not a bypass of CI, access controls or release approval. The existing DESIGN.md and HIG rules continue to apply. References are static design targets, not source screenshots or executable prototypes. The live SwiftUI app is the interactive prototype; evidence must be tied to the exact candidate revision. Do not copy proprietary third-party interfaces.

The build 47 baseline at 29ab731d8322e137a28967f21e7988fa759f88c3 has 9 successful native journeys, 24 actual screenshots, 12 distinct target screens represented (not 12 accepted). Evidence: https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/51906504515/artifacts/17896467254. Source SHA verified from archive. Remaining 33 targets lack direct baseline evidence; no simulated or invented screenshots. Compare new candidate observations against the original targets and explicitly record missing/failed evidence. No final release label until applicable 45 review, physical iPhone acceptance, accessibility, independent review and security criteria are met.

## Physical owner feedback — 26 December 2026
The owner approves the native Apple controls, Liquid Glass, navigation responsiveness and basic UX/UI of the tested IPA. This approval freezes those control implementations and palette A, not the entire product. Screenshots expose a broken Home workspace label, flat dark/light backgrounds, low contrast of the 12-week and certification navigation bars, isolated one-question lessons, unclear progress and an old briefing edition dated 16 December. Follow-up must focus on backgrounds, instructional continuity, discovery, real data and screen readability. No paid upgrade or Figma interaction required.

Comparison 4769710… to 29ab731… shows no deleted native files and no removed literal RootView accessibility identifiers. This is a limited source check, not proof every feature is available to every account. Preserve commercial/internal gates; verify route behavior and restore genuinely missing user-facing capabilities rather than exposing owner-only tools.

## Actual changes in next candidate
- Home: compact readable full-width-in-column native mission/workspace controls; remove redundant chevrons, retain system focus, original labels and native zoom behavior.
- Work: remove redundant panel heading and enclosing card; preserve structured and quick creation, existing persistence and control identifiers.
- Academy lesson: one coherent paper reading surface, restrained section dividers, tighter spacing, white answer choices on the existing paper palette. Fixed paper appearance, readable navigation contrast; native controls retained. New sequential sessions save each answer, show feedback before advancing, show a score and support retrying mistakes.
- Fine deterministic graphite and paper texture, no animation timer or network dependency, omitted for increased contrast, reduced transparency and simplified reading.
- Profile: replay the three introduction pages without resetting onboarding or account data.
- Academy: 49 additional original bilingual (FR/EN) systems/network practice questions; 49 historic global lessons retained (98 total). This is only the first complete domain bank, not 49 questions in every domain. Existing progress preserved by stable IDs; answer records persist, exact in-session cursor does not. Four prepared unit tests require Xcode; a new UI test covers correct and incorrect answers with advancement.
- Briefing: separate producer correction reviewed in PR #189 (https://github.com/Vekaid-T-Engine/vekaid-app/pull/189). No edition freshness claim until real model validation and independent publication.
- Extend existing native UI journeys with captures of Studio, certifications, careers, evidence register, briefing and version; new run only, not claims of success.
- Keep commercial/internal isolation and existing native Liquid Glass; do not replace native surface with web.

## Reference-to-code and evidence register
SHA-256 of each original PNG anchors the design target; baseline evidence IDs refer to actual exported XCTest attachments, not new build validation.
| Target | Original PNG / SHA-256 | Native source route | Build 47 actual evidence | Status |
|---|---|---|---|---|
| 01 Accueil | 01-Accueil.png / `2df7e30c899524e23b7fd2d8d56e395e7833022e789a76cd47f9dc086b6ea3d9` | RootView.home, NativeMissionHero | 01-Accueil / 4C21BC2D-2617-408A-BCA6-96B9134152F5.png | Observed; review incomplete |
| 02 Travail | 02-Travail.png / `be6531f3adac4301efdd8e4358a05f6ef4eb319b8c5148654da884cb9ccc549a` | RootView.work, missionRow | 02-Travail-Entree / E9A1CF07-70A3-491F-B1F2-0059B8DA48A8.png | Observed; review incomplete |
| 03 Académie | 03-Academie.png / `acc790daa0c80bda5f6fb818ebdcec28577a23d79871a429e728ac069363a916` | AcademyView.library | 03-Academie / BCF84D92-7A76-443C-8F0B-6BC8EC5CF18F.png | Observed; review incomplete |
| 04 Veille | 04-Veille.png / `e05aedb3f1c726b08c24865df0fa8fe087b730ae53eb74ad0356a7a7fd478b41` | NativeIntelligenceHub | 04-Veille / 54E5B6F2-5E90-4415-8252-5D7E1F08DCF5.png | Observed; review incomplete |
| 05 Profil | 05-Profil.png / `1bb9bebf7b81b775c587e523e3977a0529bd7865296756188f574cfb7a64e742` | RootView.settings | 05-Profil / 35D4AEE9-14B0-4FED-BA3A-A52CBCDF7A96.png | Observed; review incomplete |
| 06 Bienvenue | 06-Bienvenue.png / `7dc8961351b9b20b9eb1a617936964216013c02971aafcc1049985e269bb299f` | NativeOnboardingView.welcome | — | Not directly observed |
| 07 Objectif | 07-Objectif.png / `6750e543e295d9b6fed61e93c98b23bff4f66ccf19525b4b57ff2f8df4f6b3e9` | NativeOnboardingView.goalPicker | — | Not directly observed |
| 08 Connexion | 08-Connexion.png / `3a81a1799cdba9029fbf6a57d2c7406aa798941bfa48982833bbd96150f48adf` | NativeSignInView.signIn | — | Not directly observed |
| 09 Créer compte | 09-Creer-compte.png / `d3e4155e645da095df89776148dc24945067be771f7f03e6c805c58a164ffb57` | NativeSignInView.createAccount | — | Not directly observed |
| 10 Recherche | 10-Recherche.png / `2d25331f4bfcbf6aae09b6da03a8da6492c7e1092caff98a755e8ca837a53e46` | NativeCommandPalette | APPLE-GLASS-Native-search-sheet / 0627C5B2-A291-4498-BEE4-6AB56E97B48D.png | Observed; review incomplete |
| 11 Nouvelle mission | 11-Nouvelle-mission.png / `837ba4223b29e7ab1ed905bc285c2f39f016c0647817f0467b6dd5813cdedc8d` | NativeMissionEditor creating | UX-Home-Mission-Composer / D2ED76FC-DF86-4A46-8F5C-067DBBCC57FD.png | Observed; review incomplete |
| 12 Détail mission | 12-Detail-mission.png / `81466189436637a186c16cb7df824178fc2d9610fe8d1bd5854d6d6c99c97c0b` | NativeMissionEditor editing | 12-Detail-Mission / FB8FD9BD-702F-4CD3-9E65-A78C3A6980BB.png | Observed; review incomplete |
| 13 Workspace | 13-Workspace.png / `c8c2f37c6257faf5939c4e2815786422ab0376c2330c855b6a8c678376770e67` | NativeWorkspaceView | 13-Workspace / B97C9138-818D-48A3-B8D5-6981C10E73EB.png | Observed; review incomplete |
| 14 Studio | 14-Studio.png / `771ee0157d98b7e68581e726f6c313beb1e57316c8fc58d18c4ebc43b40780bc` | NativeReleaseView.swift / NativeStudioView | — | Not directly observed |
| 15 Certifications | 15-Certifications.png / `5038a498c43bc89fb833bd889e1202368032b87cf9124db94035533b9f16e477` | AcademyCertificationView | — | Not directly observed |
| 16 Parcours métiers | 16-Parcours-metiers.png / `ac9c2f9f34cb65fc7d885dc304685b0836b477a27f0c6e4829fcc6cdb65015a3` | AcademyCareerView | — | Not directly observed |
| 17 Fiche cours | 17-Fiche-cours.png / `5295946c8aaa0bff5435afa80615e696112e041299a472a2f8c71d780dfb9543` | AcademyLessonView | 17-Certification-Cours-Associe / D892953F-4042-423A-988A-DED7B5CCBF84.png | Observed; review incomplete |
| 18 Révision | 18-Revision.png / `0d91dbab54238c37d56648a73bc6c480e9dc1f55b2b60511c7940d38a3f5057c` | AcademyView.reviewSection / AcademyLessonView | — | Not directly observed |
| 19 Progression | 19-Progression.png / `f0eea89b37f3e8917ece35d0bc36b1cf1f76de211ab2d4cba057bd7749d22f22` | AcademyRoadmapView | — | Not directly observed |
| 20 Preuves | 20-Preuves.png / `f3c8c5ffc15d8cb6a41f8fb4e8914a896ab6e16467ecc99023fcfd892dfab08b` | NativeSkillEvidenceView | 08-Registre-preuves-Git / E29BAEF1-FB5C-4102-9A95-81A0BBE1FBBF.png | Observed; review incomplete |
| 21 Briefing | 21-Briefing.png / `bd1711667f63c43d244f78a6c43894464ff5698ac3c67d185e6802315f5b9636` | NativeBriefingView | — | Not directly observed |
| 22 Article | 22-Article.png / `5356b46b543c4b37de70a52fb74eac20a6c10fbac55ff4a2f607e3cadc527b95` | NativeBriefingDetail | — | Not directly observed |
| 23 Live | 23-Live.png / `c6d614108dd5bef0d1a7de05600359ec9c2a53de876e34a45c4236d9155807d2` | NativeLiveView | 04-Live / DBA057CA-2B09-41BB-A10A-7A7CB39FC0FA.png | Observed; review incomplete |
| 24 Code Intelligence | 24-Code-Intelligence.png / `e0ca225e1e59a81affb1e90c9134df844ada09616ddd0f5f00b765ffb0dcc806` | NativeCodeIntelligenceView | — | Not directly observed |
| 25 Compte | 25-Compte.png / `d43ecb2f49f6c32d01a946487c14b0da4253c8465a08119943753576bf302016` | NativeAccountCenterView | — | Not directly observed |
| 26 Langues | 26-Langues.png / `a6e9e710f1701d75fcb0141ca73da75f4762faff22750334a635f45b34ebc4f4` | NativeLanguageSettings in RootView.settings | — | Not directly observed |
| 27 Accessibilité | 27-Accessibilite.png / `7684731519aeeba2615491f837f0f58991438af03ab1c8bf5dc703ccf6e655c7` | RootView.settings accessibility section | — | Not directly observed |
| 28 Données | 28-Donnees.png / `1c8c7959b87a3a66e2c7be347d4a38267957c1cbda6ecc713bd186a0bedba02a` | RootView.settings data section / account export | — | Not directly observed |
| 29 Espace interne | 29-Espace-interne.png / `558fe88ad02ccf84a9b1398eaff7626d8aa2e98e70d7ab0ad3ff49853f867498` | RootView.settings conditional internal toggle | — | Not directly observed |
| 30 État vide | 30-État-vide.png / `2e2d07095f1fce45e3a0244e5a115a3dc73c7596ef7a0883b84f8c3eba362123` | RootView.work empty results | — | Not directly observed |
| 31 Second Brain | 31-Second-Brain.png / `889b73cb94c925838f28414fa9a72253c2f9e56c707a4550728bac9c149d2c47` | NativeWorkspaceView(notesOnly: true) | — | Not directly observed |
| 32 Note | 32-Note.png / `4a84202cfdcc2abb0972309e9e317cd0e359594b148efc50c507f9009521b131` | WorkspaceEntryEditor | — | Not directly observed |
| 33 Version | 33-Version.png / `4c15328bc60737b90ec76fb9610b1254e35ef8e3d08e4c4fea34d73a0b3c4061` | RootView.settings app-version row / NativeReleaseView (checklist is separate) | — | Not directly observed |
| 34 Profil local | 34-Profil-local.png / `ea591b4f7ce028294f8638571054a9d6b9623a80bddc26c4b935de6219ed71ef` | NativeLocalProfileView | — | Not directly observed |
| 35 GitHub | 35-GitHub.png / `879c39e594b4665cdd81d14a365fd68c50fa81b5240605a058ad451384817a99` | GitHubAuthView (sign-in, distinct from snapshot) | — | Not directly observed |
| 36 Gestion compte | 36-Gestion-compte.png / `3940058aa8a9c4626bd44c5c061ccb0820d1acd52d446292af309fd9275620f9` | NativeAccountCenterView | — | Not directly observed |
| 37 Mises à jour | 37-Mises-a-jour.png / `a8c83b1c99c61e54f6970e3be7aa933e50fbfc214fb0ce3434d111da442b0f01` | RootView.settings update-center route | — | Not directly observed |
| 38 Assistance | 38-Assistance.png / `c4bf058df81d2a132d8b430a400c49618061f917643d903c597f027d8f84b914` | NativeSupportView | — | Not directly observed |
| 39 Guardian | 39-Guardian.png / `271ea75cb751537524b1b9c849890db94bba6f2cd303d2b79cfc523206f3b0ea` | GuardianAuditsView | — | Not directly observed |
| 40 Écosystème | 40-Ecosysteme.png / `695839d46257a9c05b818ffe5f3cab25f05c0171aed95724a8d51f36e3df5fb8` | NativeEcosystemView | — | Not directly observed |
| 41 Snapshot | 41-Snapshot.png / `8a61121f545c8d77e94b613c420733484a42f60ffdd4e4d473a5396a99caf6e8` | NativeIntelligenceHub sources + NativeGitHubSnapshotView; aggregate screen exact route not established | — | Not directly observed |
| 42 Atelier | 42-Atelier.png / `9ffad3d128b34c298ca0650621a85af2c4fa7a80c6c77bf83c2c5b5601ac74ab` | NativeLegacyWorkshopView | — | Not directly observed |
| 43 Chargement | 43-Chargement.png / `451a332725010c4fc751fa46074919da265d3adb260c10f53053aadff0c5cb32` | NativeBriefingView refreshing / skeleton | — | Not directly observed |
| 44 Erreur | 44-Erreur.png / `ffeb94b7d535fbea9eab1fa5ed9f1338540aafaccef4f5fdb4763eaffc8298c0` | NativeBriefingView failed refresh / empty edition | — | Not directly observed |
| 45 Confirmation | 45-Confirmation.png / `89c3b3e542ae4cce43c15460ad68326aaa18bb8a4d314545912fa0bd95950a70` | NativeAccountCenterView confirmDeletion; no destructive test on real account | — | Not directly observed |

## Delivery control
Do not require Figma to certify an otherwise verified native release. Do not waive remaining visual, functional, accessibility, security, independent and owner device checks. An unsigned IPA is a candidate for user testing, not an App Store release. No changes to the shared Harness score or protected branches.
