# VEKAID Native — rectification produit après la recette physique du build 25

Directive du propriétaire du 7 décembre 2026. Branche `claude/vekaid-product-rectification`, partie de `c035fd0` (code du build 25). **La PR #169 et le build 25 restent inchangés** : ils sont la référence technique.

## 0. Verdict de la recette physique (propriétaire, 7 décembre)

- Build **1.0.0 (25)**, SHA-256 `8f75480abff71724a1d21aaa6df593526f1949b030383de42d3987ab01dd7cf4`, installé avec succès sur iPhone.
- **Technique : OK. Fonctionnel et commercial : NON validé.**
- Constats : outil personnel du propriétaire (ses projets, agents et organisation visibles) ; proposition de valeur floue ; navigation peu intuitive ; pas de guidage ni de personnalisation ; la connexion GitHub ne change rien ; Apple et Google absents ; synchronisation insuffisante ; traductions partielles ; interactions historiques perdues ; sections peu différenciées.

Leçon : une app peut passer 43 tests UI et 209 tests unitaires et échouer sur sa proposition de valeur. Les tests prouvaient ce qu'ils vérifiaient, pas que l'app était utile à un client.

## 1. Matrice de parité et d'exigences

Statuts : **PASS** (preuve citée), **FAIL**, **UNVERIFIED** (non prouvé), **N/A**. « Run » = CI publique gratuite `native-ios-build.yml`.

| # | Exigence historique | Source | État Web | État Native (build 25) | Écart | Priorité | Correction | Test | Preuve / statut |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Dock tactile : glisser continu, capsule sous le doigt, sélection au relâchement, annulation, synchronisation avec l'écran | PR Web #136, #140, #141 (1–2 déc.), `v23-core.js`, `tests/native-dock-drag.cjs` | Présent | Toucher seulement | **Régression** | P0 | `aa55605` | `NativeDockDragJourneyTests` (gestes réels, FR et AR) ; `NativeSignatureTests` (géométrie, seuils) | Run en cours : UNVERIFIED ; iPhone physique : à faire |
| 2 | Icônes originales du dock (today, work, learn, intel, you) | `v23-core.js` `icons`, `v23.css` `.v23-icon` (trait 1,8) | Présent | SF Symbols génériques | **Régression** | P0 | `aa55605` : tracés SVG portés en `Path` | `testDockKeepsTheFiveOriginalIcons` | UNVERIFIED (run) |
| 3 | Animation d'entrée de l'icône active (280 ms, 92 % → 100 %) et glissement 220 ms `cubic-bezier(.22,1,.36,1)` ; aucune avec Réduire les animations | `v23-core.js` CSS `vekNativeIcon`, `--vek-native-ease` | Présent | Ressort générique | Écart | P1 | `aa55605` | Revue visuelle sur appareil | UNVERIFIED |
| 4 | Séparation A / B / C : rien du propriétaire dans l'expérience client | Directive §3 | Web aussi personnel | Visible partout | **Manquant** | P0 | `f6fe486` + masquage de l'objectif « agents » à l'accueil : réglage « Espace interne VEKAID », désactivé par défaut | `NativeInternalSpaceTests`, `NativeInternalSpaceJourneyTests`, `NativeCommercialBuildJourneyTests`, contrôle d'exclusion CI et IPA | UNVERIFIED (run). **Étape 1 (7 déc.) : les données internes ne sont plus dans l'app commerciale** ; app séparée `VEKAIDInternal`. **Limite : le code des 23 fichiers internes reste compilé dans l'app commerciale** (`BUILD-VARIANTS.md`) |
| 5 | Connexion GitHub utile : profil, dépôts autorisés, PR, issues, révocation, états explicites | Directive §5 ; `GitHubAuth-SETUP.md` | Identité | Identité seulement, portée vide | **Manquant** | P1 | Conception : `ACCOUNTS-ARCHITECTURE-DECISION.md` §5 | — | Décision propriétaire (GitHub App) |
| 6 | Connexion Apple et Google officielles | Directive §4 | Absent | Absent | Manquant, **bloqué** | P1 | Aucune : exige l'Apple Developer Program payant | — | N/A tant que l'adhésion n'existe pas ; aucun bouton factice |
| 7 | Comptes, isolation, synchronisation Web ↔ mobile, export, suppression | Directive §2, §10 | Local | Local + export JSON | Manquant (structurel) | P1 | Dossier de décision §3–4 | Scénarios C et D | Décision propriétaire |
| 8 | Mode invité et hors ligne conservés | Directive §2 | Oui | Oui | — | — | Conservé | Suites existantes | PASS (run 47769772524) |
| 9 | Accueil par profil (débutant, étudiant, technicien, développeur, pro IT, reconversion cyber) | Directive §6 | Objectifs | 6 objectifs de navigation | Écart | P1 | `NativeLearnerProfile.swift` : choix de profil facultatif sur l’Accueil, enregistré sur l’appareil et isolé par compte ; carte « Pour vous » avec 3 écrans clients réels par profil, jamais un écran interne ; 16 langues. Aucun module créé ou masqué | `NativeLearnerProfileTests` ; `NativeForYouJourneyTests` (choix, ouverture de Release, persistance après relance, changement de profil vers l’Académie cybersécurité ; **cas de Dot** : objectif changé après visite de l’Académie, puis redemandé après retrait du filtre) | UNVERIFIED (run) ; compréhension réelle : scénario F |
| 10 | Veille : édition du jour, vraie date, jamais une ancienne édition présentée comme du jour | Directive §12 | Oui | Étiquette « Édition ancienne » si périmée (`NativeIntelligenceHub`) ; lecture vocale `NativeBriefingSpeech` | À vérifier | P1 | — | `testIntelligenceOpensRealBriefingAndReportsAppVersion` | Partiel : actualisation quotidienne réelle UNVERIFIED |
| 11 | 16 langues | Exigence permanente | 16 | 16 ; traductions partielles signalées | Écart | P1 | Mission traduction (fichiers `*Copy.swift`) ; nouveaux textes de ce lot fournis en 16 langues | `testCopyCoversAllSupportedLanguages` | Partiel |
| 12 | Logo V argent, graphite, orbite, vague de points | Récupération visuelle (PR #169) | Présent | Restauré | — | — | Build 25 | Comparatifs `comparatifs-c035fd0` | PASS (simulateur) |
| 13 | Gestes de panneau : retour par le bord, fermeture par l'en-tête | Branche Web `feat/native-panel-gestures` | Présent | Retour par le bord natif (NavigationStack) ; fermeture des feuilles native | À vérifier | P2 | — | — | UNVERIFIED |
| 14 | Retour tactile au toucher du dock et retour haptique | Branche `claude/native-motion-post-recette` (`fd325bc`) | Partiel | Non fusionné | En attente | P2 | Réappliquer sur le nouveau dock après validation : conflit attendu sur `dockButton` | `NativeSignatureTests` (jetons) | Non fusionné, sur décision propriétaire |
| 15 | Privacy Manifest, permissions, déclarations | Directive §14 ; ProofGate build 25 | — | `PrivacyInfo.xcprivacy` absent | **Manquant** | P1 (avant App Store) | — | ProofGate | UNVERIFIED (Dot) |
| 16 | Studio, Release & Discover : client ou interne ? | Directive §3, décision du 7 déc. | — | Studio ouvre le catalogue des projets du propriétaire ; Release = check-list de publication générique, 16 langues | Studio = C ; Release = A | P1 | Audit `BUILD-VARIANTS.md` §6 ; déplacement de Studio soumis au propriétaire | — | Audit fait, aucune suppression |

## 2. Principes UX/Motion appliqués au dock

| Principe | Application |
|---|---|
| Origin Awareness | La capsule part de l'élément actif et y revient |
| Interruptible Motion | Un nouveau toucher reprend la capsule là où elle est |
| Doherty Threshold | Pendant le glisser, aucune animation : la capsule est sous le doigt à chaque image |
| Slow In / Slow Out, Timing | 220 ms, courbe historique ; 280 ms pour l'icône |
| Fitts | Cibles sur toute la hauteur du dock (≥ 48 pt) |
| Frequency of Use | Le dock reste l'accès le plus rapide aux cinq sections |
| Von Restorff | Capsule claire, seule zone lumineuse du dock |
| Anticipation | Aperçu de l'élément le plus proche avant le relâchement |

Les autres principes (Exaggeration, Staggering, Squash and Stretch, Rubber Banding, Hick, Follow-through, Arcs, Secondary Action, Solid Drawing, Peak-End) ne sont pas appliqués au dock. Ils seront revus écran par écran, avec comparaison avant/après.

## 3. Sources de référence

- Analyses vidéo déjà faites : `workflow/ADDENDUM-*-VIDEO-REFERENCES.md` et `ADDENDUM-*-PRODUCT-UX-VALIDATION.md` dans le journal privé. Elles ne sont pas réanalysées.
- **Sources manquantes** : les vidéos de référence Apple, Uber, Duolingo et Strava citées par la directive ne sont pas accessibles depuis cette session. Elles n'ont pas été vues ici ; aucune analyse n'est revendiquée.

## 4. Scénarios de validation (utilisateurs fictifs, indépendants du propriétaire)

| Scénario | Ce qui est vérifiable maintenant | Statut |
|---|---|---|
| A. Nouvel utilisateur | Accueil sans Guardian, projets, agents, tableau de PR (test UI) | UNVERIFIED (run) |
| B. Utilisateur GitHub | Bloqué : conception §5 | Non commencé |
| C. Isolation de comptes | Stockage personnel par espace (missions, profil local, profil d’apprentissage) ; pas encore de connexion | `NativeAccountSpaceJourneyTests` : deux comptes neufs, A ne voit rien de B et retrouve ses données — UNVERIFIED (run) |
| D. Synchronisation | Bloqué : pas de sync | Non commencé |
| E. Dock tactile | Tests UI de gestes réels, FR et AR | UNVERIFIED (run) ; iPhone physique à faire |
| F. Compréhension réelle | Exige de vraies personnes ; **jamais simulé** | Non commencé |

## 5. Niveaux de validation de ce lot

- **Technique** : en attente du run CI.
- **UX / fonctionnel** : en attente de la recette physique (dock au doigt).
- **Commercial** : non revendiqué ; dépend des décisions du dossier `ACCOUNTS-ARCHITECTURE-DECISION.md`.
