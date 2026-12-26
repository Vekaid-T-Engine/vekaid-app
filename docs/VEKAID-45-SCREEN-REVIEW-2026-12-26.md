# VEKAID — 45-screen native visual review / 26 December 2026

Release gate: **BLOCKED** until design review and native evidence exist for each relevant screen. Do not generate any IPA from the candidate while this document is incomplete. Baseline native source `5960b79feac5155d7d718e5f6bac96a05436f912`, equivalent app code to build 44 (`4769710c183b3bfb722f21ef6d0cda32130eadfb`). Baseline screenshot/video run 51838970585, artifact 17869966256. Original owner-approved 45 PNGs recovered from Library archive `VEKAID-Maquettes-45-ecrans.zip` (23 Dec). Original design is the source, not a reconstruction; no PNG is a compiled screen. Existing Apple Figma kit retained; Figma MCP Starter currently rate limited. No upgrade. Existing assets only, native SwiftUI, no web views or new dependencies. Preserve 16 languages, account isolation, internal routes, real availability, local state and accessibility.

## Seven levels
1. Brief: replace recurring card-grid appearance with original editorial hierarchy, real native interaction, functional data and safe states; no additional spend.
2. References: recovered original 45 screens and Direction-artistique.md; prior 26 mobile app references and Open UI guides already documented, not copied. Use original photos already bundled.
3. Native design rules: SwiftUI controls, 44 pt minimum expanded hit targets, Dynamic Type, RTL, reduced motion, actual data and permissions, no fake states.
4. Design contract: use the recovered 45 visual targets, graphite/blue titanium, primary/action distinction, photo where useful, flatter editorial rows, paper panel in Academy (not full light-mode conversion yet).
5. Component code: same real storage and actions; redesigned native hero, dock, route rows, paper Academy header, editor, intel, profile/account, support, code/workshop, briefing, release/studio, onboarding, search and workspace. No new photo animation. Motion retained in existing native navigation, press, drag/haptics, and actual value/state transitions.
6. Figma: exact existing file; blocked by Starter quota. Do not mark as complete; replace neither Figma nor design by screenshots.
7. Design review: previous native screenshots are real; new simulator evidence must be checked visually, screen-by-screen, before IPA. No automatic release on this isolated branch. Harness gate remains blocked pending independent evidence and user visual acceptance.

## Coverage matrix
`direct` = candidate source changed in this screen; `shared` = changed shared component, not individual redesign proven; `unresolved` = no screen-level visual evidence or exact route not established. All require a new native capture or explicit reason not reachable. Internal-only routes remain gated. Baseline capture refs are filename labels in existing xcresult, not target screenshots.

| # | Target (approved PNG) | Native implementation / binding | Candidate scope | Baseline evidence |
|---|---|---|---|---|
| 01 | Accueil | RootView.home, NativeMissionHero | direct | 01-Accueil |
| 02 | Travail | RootView.work, missionRow | direct | 02-Travail |
| 03 | Académie | AcademyView.library | direct | 03-Academie |
| 04 | Veille | NativeIntelligenceHub | direct | missing |
| 05 | Profil | RootView.settings | direct | 05-Profil |
| 06 | Bienvenue | NativeOnboardingView.welcome | direct | missing |
| 07 | Objectif | NativeOnboardingView.goalPicker | shared | missing |
| 08 | Connexion | NativeSignInView.signIn | direct | missing |
| 09 | Créer compte | NativeSignInView.createAccount | direct | missing |
| 10 | Recherche | NativeCommandPalette | direct | missing |
| 11 | Nouvelle mission | NativeMissionEditor creating | direct | UX-Home-Mission-Composer |
| 12 | Détail mission | NativeMissionEditor editing | direct | missing |
| 13 | Workspace | NativeWorkspaceView | direct | missing |
| 14 | Studio | NativeReleaseView.swift / NativeStudioView | direct | missing |
| 15 | Certifications | AcademyCertificationView | shared | missing |
| 16 | Parcours métiers | AcademyCareerView | shared | missing |
| 17 | Fiche cours | AcademyLessonView | shared | missing |
| 18 | Révision | AcademyView.reviewSection / AcademyLessonView | shared | missing |
| 19 | Progression | AcademyRoadmapView | shared | missing |
| 20 | Preuves | NativeSkillEvidenceView | direct | missing |
| 21 | Briefing | NativeBriefingView | direct | missing |
| 22 | Article | NativeBriefingDetail | direct | missing |
| 23 | Live | NativeLiveView | direct | 04-Live |
| 24 | Code Intelligence | NativeCodeIntelligenceView | direct | missing |
| 25 | Compte | NativeAccountCenterView | direct | missing |
| 26 | Langues | NativeLanguageSettings in RootView.settings | shared | missing |
| 27 | Accessibilité | RootView.settings accessibility section | shared | missing |
| 28 | Données | RootView.settings data section / account export | shared | missing |
| 29 | Espace interne | RootView.settings conditional internal toggle | shared / internal only | missing |
| 30 | État vide | RootView.work empty results | shared | missing |
| 31 | Second Brain | NativeWorkspaceView(notesOnly: true) | shared | missing |
| 32 | Note | WorkspaceEntryEditor | shared | missing |
| 33 | Version | RootView.settings app-version row / NativeReleaseView (checklist is separate) | shared / exact target review | missing |
| 34 | Profil local | NativeLocalProfileView | shared | missing |
| 35 | GitHub | GitHubAuthView (sign-in, distinct from snapshot) | unresolved / auth screen-specific redesign | missing |
| 36 | Gestion compte | NativeAccountCenterView | direct | missing |
| 37 | Mises à jour | RootView.settings update-center route | shared / exact destination review | missing |
| 38 | Assistance | NativeSupportView | direct | missing |
| 39 | Guardian | GuardianAuditsView | direct / internal only | missing |
| 40 | Écosystème | NativeEcosystemView | direct / internal only | missing |
| 41 | Snapshot | NativeIntelligenceHub sources + NativeGitHubSnapshotView; aggregate screen exact route not established | unresolved / internal only | missing |
| 42 | Atelier | NativeLegacyWorkshopView | direct | missing |
| 43 | Chargement | NativeBriefingView refreshing / skeleton | shared / state-specific review | missing |
| 44 | Erreur | NativeBriefingView failed refresh / empty edition | shared / state-specific review | missing |
| 45 | Confirmation | NativeAccountCenterView confirmDeletion; no destructive test on real account | shared / exact modal not redesigned | missing |

## Safety and evidence
The candidate is not the final 45-screen refactor. The 45 source maps cover the entire approved archive but not all individual refinements. No new build, native preview, performance, Figma completeness or physical-device acceptance is claimed solely from source changes. The test target can compile a simulator app; its screenshot/video output is a review artifact only. The existing physical iPhone IPA workflow push branches remain unchanged. No main-branch change. Do not copy fictional data or enable unavailable external features. Only publish a new IPA once the user sees the actual after-captures and remaining visual gaps are resolved.
