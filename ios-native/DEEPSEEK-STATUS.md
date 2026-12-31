# DeepSeek — registre d’audit et de développement natif

## Règle permanente de validation VEKAID — 30 décembre 2026

Cette règle remplace tous les anciens critères, listes de tâches et consignes de reprise contradictoires, y compris les mentions historiques ci-dessous. Elle s’applique à tous les intervenants et aux prochaines reprises.

- Seules validations autorisées sous Windows/WSL : revue de code, `swiftc -parse`, harnais Swift purs, scripts Python, `git diff --check` et vérification GitHub. Choisir les contrôles pertinents sans répéter ceux déjà acquis.
- Accepter le travail sur les preuves obtenues dans ce périmètre. Aucun autre contrôle à demander, à substituer, à programmer ou à maintenir en attente. Aucun blocage ni boucle pour une exécution hors périmètre.
- Distinguer « vérifié statiquement », « exécuté sous Windows/WSL » et « non exécuté sur iPhone ». Cette dernière mention est une limite factuelle uniquement. Les fichiers de tests natifs peuvent être livrés comme code source sans obligation d’exécution.
- Conserver les preuves historiques sans en déduire une validation sur appareil. Aucun changement de production ni dépense supplémentaire.

Date : 30 décembre 2026
Branche : `deepseek/native-p0-voice-20261229`
Base candidate ChatGPT au début de la passe : `candidate/native-build70-20261229` = `033b97d`
Candidate distante observée après push : `562fdf6` (non fusionnée ; voir §6)
Commit de branche avant cette passe : `6e0f47f` (correctifs e-mail, narration, onboarding)
Nouveaux commits de cette passe :
- `3a1309f` — Localize personal setup and email auth screens in 16 languages
- `5043c7b` — Harden email account opening and deletion recovery
- `ce771bb` — Draft Firebase verification and password reset email templates
- commit suivant : ce fichier (`ios-native/DEEPSEEK-STATUS.md`)

Statuts : 🔴 Absent · 🟠 Partiellement développé · 🔵 Développé mais non compilé/exécuté sur iOS · 🟢 Fonctionnel et vérifié · ⚫ Bloqué par une dépendance extérieure.

Aucun simulateur, aucune compilation IPA, aucun test iPhone, aucune modification Firebase/GitHub Actions/Guardian/Harness, aucune fusion.

## 0. Passe Lot 2 — branche `deepseek/build70-lot2-750d612`

Base : `f2d8921` (règle Windows/WSL), worktree propre au départ. Aucun merge, aucune modification de la candidate ni des fichiers interdits. Validation limitée à la règle Windows/WSL ; aucun simulateur, Xcode, IPA ou test iPhone.

| Lot | État | Fichiers / preuves ciblées | Commit |
|---|---|---|---|
| 1. Comptes et récupération | 🟠 code livré, non exécuté sur iOS | `NativeAccountSession` : chargement strict du registre, échec de lecture distingué d’un compte absent, reprise `USER_NOT_FOUND`, rollback si sauvegarde Keychain échouée (closures remplaçables). `NativeEmailAuthView` : mode e-mail désactivé pendant requête. Tests ciblés ajoutés dans `NativeEmailAuthTests` et `NativeAccountsTests` (données fictives, isolation invité/comptes). `swiftc -parse` ciblé OK ; `git diff --check` OK. | `4e12ee3` |
| 2. Accueil et accessibilité | 🟠 code livré, non exécuté sur iOS | `NativeOnboardingView` : 7 étapes nommées (`stepCount`), compteur localisé, libellés Retour/Passer, saut explicite et retour édition conservés, titres multilignes. `NativeSignInView` / `NativeEmailAuthView` : libellés et messages multilignes. Test statique 7 étapes / 6 profils / 16 langues ajouté dans `NativeOnboardingTests`. `swiftc -parse` ciblé OK ; `git diff --check` OK. | `1b23079` |
| 3. Traductions | 🟠 table prioritaire ajoutée, non branchée aux vues | Inventaire indicatif du 30/12 : 39 fichiers Swift contiennent encore 798 motifs FR/EN directs (`tr(`, comparaison `fr`, ternaire), hors tables localisées. Nouvelle table `NativeBriefingCopy` : 24 clés × 16 langues pour le flux Veille, variables `{count}`/`{total}` et nombres localisés via `NativeLocalizedCount`. Test `NativeBriefingCopyTests` ajouté. Harnais Swift pur 16 langues/24 clés : `BRIEF_COPY_OK`. `swiftc -parse` ciblé OK ; `git diff --check` OK. | `c25cf0f` |
| 4. Carrière | 🟠 code livré, non exécuté sur iOS | `NativeApplicationPrep` : brouillon plus récent jamais écrasé (`save(replacing:at:)`), signalement des modifications non enregistrées, récupération affichée des textes dont la preuve a disparu sans les partager ni les effacer à l’enregistrement. `NativePortfolioView` : reprise possible malgré une preuve manquante ; `shareReference` limité aux URL http(s) publiques (blocage `vekaid-*`, chemins locaux, hôtes privés, identifiants intégrés). `NativeCareerGoalView` : confirmation de suppression révoquée si le cap actif change. Tests ajoutés dans `NativeApplicationPrepTests` et `NativeSkillEvidenceTests` (HTML sans fuite de références). `swiftc -parse` ciblé OK ; `git diff --check` OK. | `c12408d` |
| 5. Sauvegardes | 🟠 code livré, non exécuté sur iOS | Limites avant/après encodage vérifiées dans `NativeMissionBackup`, `NativeSkillEvidence` et l’enveloppe chiffrée. `NativeSecureEvidenceView` : messages de dépassement de taille distincts et sans données, effacement des champs clé/confirmation/récupération à la fermeture et à la disparition. `NativeMissionImportView` : espace de compte enregistré puis revérifié avant l’ajout. `NativeWorkspaceView` : chemin de compte et révision des données revérifiés avant l’import. Tests synthétiques sans doublons ajoutés (30 missions + rejeu, 3 groupes Workspace + rejeu, limites d’enveloppe). `swiftc -parse` ciblé OK ; `git diff --check` OK. | `ef0c564` |
| 6. Veille | 🟠 code livré, non exécuté sur iOS | `NativeBriefingEdition` : fenêtre de fraîcheur réseau par source (24 h `live`, 48 h `pages`), rejet des URL dupliquées pour toutes les sources et des identifiants dupliqués `live`, compteurs `verifiedArticleCount` / `isPartialEdition` pour les éditions de moins de 15 articles. `NativeBriefingRead` / `NativeBriefingRepository` : `publishedAt` distinct de `retrievedAt`, date de récupération conservée dans le cache et l’historique, relecture hors ligne d’une édition ancienne avec date intacte. `NativeBriefingStudyView` : questions limitées au résumé et aux sections réellement valides, message explicite sans réponse source. Tests ajoutés dans `NativeBriefingTests` et `NativeBriefingStudyTests` ; harnais Swift pur : `BRIEFING_LOT6_OK`, typecheck ciblé OK, `swiftc -parse` OK ; `git diff --check` OK. | `2b5366a` |
| 7. Second Brain | 🟠 code livré, non exécuté sur iOS | `NativeWorkspaceLinksView` : liens stockés par espace de compte, réconciliation sur snapshot (suppression des liens orphelins, boucles et doublons, conservation à la restauration des deux notes). `NativeWorkspaceActivityView` : fenêtre de 7 jours sur minuit local et échéances de révision par jours calendaires (DST), transactions limitées à l’espace capturé. `NativeUnifiedSearchView` : bornes de dates inclusives/exclusives et validation des jours impossibles, historique désactivé effacé, résultats et historique liés au jeton de compte. `NativeLearningThreadsView` : jeton de compte dans les vues et écritures sur un chemin unique par opération. Tests ajoutés dans `NativeSecondBrainTests` ; harnais Swift pur : `SECOND_BRAIN_LOT7_OK`, `swiftc -parse` ciblé OK ; `git diff --check` OK. | `945197d` |
| 8. Académie | 🟠 code livré, non exécuté sur iOS | `AcademySession` : reprise dans l’ordre exact du checkpoint (même si le catalogue est fourni dans un autre ordre), échec fermé si une question manque, rejet des checkpoints incohérents, réponse restaurée jamais recomptée ni rejouée. `AcademyPracticeBank` : contrat unique de taille pour 5/10/15/30 min (2/3/5/10) et plafond niveau « new » à 3, domaines profil/intérêt limités au catalogue publié. `AcademySafetyExercise` / `TicketLabField` : références de preuve stables (`vekaid-exercise:…-v1`, `vekaid-lab:ticket-redaction-v1`) indépendantes de la langue et de l’URL. `NativeEvidenceReviewView` : statuts explicitement déclaratifs et non validés/authentifiés, clé de stockage par compte. Tests ajoutés dans `AcademyLot8Tests` ; harnais Swift pur : `ACADEMY_LOT8_OK`, `swiftc -parse` ciblé OK ; `git diff --check` OK. | `720fe43` |
| 9. Diagnostics | 🟠 code livré, non exécuté sur iOS | `NativeIncidentNotebookView` : brouillon unique conservé entre étapes et navigations, verrouillage des choix dès la première observation, confirmation avant abandon d’un incident commencé, fiche suivie par identifiant explicite puis rechargée exactement après édition ou suppression dans Workspace/Historique. `NativeVerifiedStatusView` : statuts distincts vérifié / ancien / inconnu / indisponible (icônes, résumé, historique et rapport), décodage rétrocompatible de l’historique `available`, fraîcheur à 1 h séparée. `NativeReleaseReviewLog` / `NativeReleaseView` : brouillon de recette conservé pendant les allers-retours, rapport partagé sans les notes libres, rappel que la sauvegarde de checklist n’exporte jamais les notes. Tests ajoutés dans `NativeDiagnosticsLot9Tests` ; harnais Swift pur : `DIAGNOSTICS_LOT9_OK`, `swiftc -parse` ciblé OK ; `git diff --check` OK. | `478e840` |
| 10. Connect iOS | 🟠 code livré, non exécuté sur iOS | `NativeLiveView` : statut `timedOut` distinct de l’indisponibilité (copie 16 langues reprise de `live-locales.js`), tickets de génération invalidés à la déconnexion/au cycle de vie pour ignorer les retours tardifs, `busy` libéré même si le relevé initial est refusé, politique de polling pure couvrant pause/reprise/visibilité/expiration. `InvitationPresenceView` : une annonce Bonjour reste purement informative (aucun jeton ni autorisation), `.waiting` traité comme indisponibilité, délai et indisponibilité distincts et orientés vers le QR. `NativeWindowsConnectionGuide` : QR toujours requis à l’étape 3, même avec annonce locale. Tests ajoutés dans `NativeConnectLot10Tests` ; harnais Swift pur : `CONNECT_LOT10_OK`, `swiftc -parse` ciblé OK ; `git diff --check` OK. | `5702e27` |
| 11. Documents et OCR | 🟠 code livré, non exécuté sur iOS | `NativeEvidenceAttachment` : distinction `empty`/`limit` avant lecture et pendant le flux borné, lecture de fichier régulier uniquement. `NativeEvidenceAttachmentView` : sélection OCR invalidée et tâche annulée à tout changement de fichier, retrait ou changement de source, résultats tardifs ignorés ; messages dédiés fichier vide/format non pris en charge en 16 langues ; conservation du texte déjà saisi déjà couverte par le bouton explicite d’insertion d’extrait (`6979472`). `remove`/`checkSpace` limitent l’écriture à l’espace de compte actif ; test d’isolation ajouté. Tests : `NativeEvidenceAttachmentTests` (iOS) et `NativeAttachmentLot11Tests` (pur) ; harnais Swift pur : `ATTACHMENTS_LOT11_OK`, `swiftc -parse` ciblé OK ; `git diff --check` OK. | `e1742ab` |
| 12. Revue transversale (lecture seule) | 🟠 revue statique livrée, non exécutée sur iOS | Diff IPA 69 → candidate `68ac151` (puis candidate observée `6d37cb3`), widget, Studio et livraison. `swiftc -parse` : candidate `68ac151` 303 fichiers exit 0 ; `6d37cb3` 269 fichiers principaux/tests exit 0 ; HEAD 274 fichiers exit 0. Scripts Python/Node : compilation syntaxique OK. Constats détaillés §12 : plist de la cible interne incomplet, corbeille Studio sans libellé d’accessibilité dans `68ac151` (corrigée dans `6d37cb3`), FR/EN résiduels, typecheck iOS non exécuté. | commit registre `[skip ci]` |

Limites : aucune exécution XCTest ni SwiftUI iOS ; les vues des autres modules ne sont pas modifiées par le lot 3 (tables préparées séparément, conformément au périmètre). La revue linguistique humaine des 16 langues reste une vérification éditoriale non réalisée.

## 1. Matrice d’audit — exigences IPA 68/69 et axes attribués

| Fonctionnalité demandée | État | Implémentation existante (fichiers / fonctions) | Commit de référence | Défauts constatés / corrigés | Travail restant | Validation nécessaire |
|---|---|---|---|---|---|---|
| Internationalisation complète 16 langues | 🟠 | Tables 16 langues existantes : `NativeOnboarding`, `NativeCommerceCopy`, `NativeTextScale`, `NativeLearnerProfileCopy`, etc. Cette passe ajoute `NativePersonalSetupCopy` (40 clés × 16) et `NativeAuthCopy` (15 clés × 16). | `3a1309f` | Onboarding personnel (7 étapes, identité, photo) et écrans connexion/e-mail étaient en FR/EN codé en dur ; remplacés par les tables. | Le reste de l’app garde des chaînes FR/EN : scan indicatif = 97 fichiers avec littéral français/`tr(`/comparaison `fr`, 485 `tr(`, 159 comparaisons `fr` (inclut des tables localisées légitimes). | Revue linguistique des 16 langues ; test iPhone ; vérification RTL arabe. |
| Suppression des FR/EN codés en dur | 🟠 | `NativeOnboardingView.swift` : `tr(fr,en)` et `language.identifier == "fr"` supprimés. `NativeSignInView.swift`, `NativeEmailAuthView.swift` : titres, aide lien, placeholder, œil, autres options migrés vers `NativeAuthCopy`/`NativeOnboarding.text`. | `3a1309f` | `NativeOnboardingView` : 0 occurrence restante ; `NativeSignInView`/`NativeEmailAuthView` : 0 occurrence restante. | 95 autres fichiers indicatifs encore concernés (hors périmètre de cette passe). | Scan statique à refaire après autres lots ; revue visuelle. |
| Onboarding fiable | 🔵 | `NativeOnboarding` (accueil/objectifs 16 langues), `NativePersonalSetup` 7 étapes, `NativePersonalIdentity`, `NativePersonalPhotoPicker` ; Retour étape 1 et effacement alias déjà corrigés en `6e0f47f`. | `3a1309f` (i18n), `6e0f47f` (fiabilité) | Choix niveau/objectif/intérêts, minutes, placeholder prénom, « Bonjour », objectif profil et photo étaient FR/EN ; désormais localisés avec placeholders interpolés. | Pas de test d’interaction/geste ; pas de vérification grand écran ni VoiceOver réel. | Recette iPhone : 7 étapes, Retour/Passer, saisie nom, photo, relance. |
| Auth Firebase et sessions | 🔵 | `NativeEmailAuth` (REST Identity Toolkit), `NativeAccountSession`, `NativeAccountRegistry`, `NativeEmailSessionStore` (Keychain). Flux connexion/création/session/refresh/suppression. | `5043c7b`, `6e0f47f` | `openVerified` ignorait l’échec d’écriture Keychain et ouvrait un compte sans jeton de suppression : annulation/fermeture ajoutée. Suppression locale : marqueur de reprise ajouté. | Aucune compilation iOS/SwiftUI ; état réel Firebase et persistance Keychain non testés ici. | Compilation iOS, test simulateur/appareil avec transport réel autorisé, recette `RECETTE-AUTH-P0.md`. |
| Vérification / renvoi / réinitialisation e-mail | 🔵 | `signUp` → `SignUpOutcome` conservant la session si premier envoi échoue ; renvoi avec cooldown 60 s ; `verificationCode(from:)` valide le lien projet ; `applyVerificationLink` ; reset sans énumération de comptes. | `6e0f47f`, `5043c7b` | Ajout du mapping `USER_NOT_FOUND` → `.userNotFound` (compte Firebase déjà supprimé) pour permettre la reprise locale ; échec d’enregistrement Keychain traité. | `USER_NOT_FOUND` à confirmer sur réponses réelles Secure Token ; livraison/spam non testés. | Test iPhone : réception, lien, renvoi, réinitialisation, ancien mot de passe refusé. |
| Modèles professionnels d’e-mails Firebase | 🟠 / ⚫ | Brouillon local `firebase/EMAIL-TEMPLATES-DRAFT.md` : vérification + réinitialisation FR/EN, placeholders `%LINK%`/`%EMAIL%`, cadre et recette. | `ce771bb` | Aucun modèle console appliqué volontairement. | 14 autres langues non rédigées ; bouton HTML/logo et réputation d’expéditeur non modifiables sans configuration autorisée. | Accord propriétaire + application console + test boîte réelle. |
| VoiceOver | 🟠 | Labels/headers/traits ajoutés dans `NativeOnboardingView` (titre étape, choix sélectionnés, icônes masquées, Retour/Skip) et `NativeEmailAuthView` (titre, picker type de compte, œil mot de passe, titres, DisclosureGroup). | `3a1309f` | Certains icônes décoratives étaient lues ; titres sans trait header ; œil sans libellé 16 langues. | Audit VoiceOver du reste de l’app non fait ; pas de test lecteur d’écran réel. | Test VoiceOver iPhone sur onboarding/auth. |
| Dynamic Type et tailles d’écran | 🟠 / 🔵 | `NativeTextScale` (6 libellés × 16 langues) existant ; dans cette passe : `fixedSize(horizontal:false, vertical:true)` sur titres/textes d’explication, `NativeTouchTargets.minimum` pour Retour/Skip/choix/photo/œil, multilignes centrés. | `3a1309f` | Risque de troncature des libellés longs et zones < 44 pt dans onboarding/e-mail. | Vérification aux tailles d’accessibilité extrêmes non faite ; autres écrans non audités. | Test iPhone tailles AX1–AX5, rotation/écrans compacts. |
| Détection erreurs Swift / concurrence / crash / pertes de données | 🔵 | `NativeAccountSession` `@MainActor` ; `NativeAccountRegistry.delete` déplacé vers `NativeAccountFolderStaging` (phase de déplacement tout-ou-rien avant effacement des préférences). Marqueur de suppression serveur par UUID. | `5043c7b` | 1) suppression serveur réussie + échec local bloquait le compte pour toujours → marqueur de reprise + `USER_NOT_FOUND` ; 2) préférences effacées avant échec dossier → dossiers déplacés de côté d’abord, rollback si échec ; 3) `openVerified` ouvrait sans jeton → rollback. | Pas de compilation iOS ni d’analyse statique avancée (Swift concurrency diagnostics) ; échec de suppression finale des dossiers déplacés reste best-effort. | Compilation Xcode avec warnings concurrence ; test dossier verrouillé/échec. |
| Nouveaux tests unitaires ciblés | 🔵 | `NativeOnboardingTests` (copie personal setup 16 langues + interpolation), `NativeAuthCopyTests` (15 clés × 16), `NativeEmailAuthTests` (reprise suppression + `USER_NOT_FOUND`), `NativeAccountFolderStagingTests` (déplacement/suppression + rollback). | `3a1309f`, `5043c7b` | Tests ajoutés mais runner XCTest iOS indisponible. | Exécuter la suite XCTest sur Xcode/iOS. | Runner iOS (non disponible ici). |

## 2. Vérifications réellement exécutées

- `swiftc -parse` (Swift 6.4.4 Linux via WSL) sur **262 fichiers Swift** de `Sources`, `Tests`, `HostedTests`, `App` : **PARSE_ALL_OK**. Parse seul : ne typechecke pas SwiftUI/UIKit/Security.
- Harnais Swift purs compilés et exécutés via WSL :
  - `check_copy.swift` + `NativePersonalSetupCopy.swift` + `NativeAuthCopy.swift` → **COPY_OK** (16 langues, toutes clés non vides, interpolation `{n}`/`{name}`, repli `en`).
  - `check_staging.swift` + `NativeAccountFolderStaging.swift` → **STAGING_OK** (déplacement/écartement des dossiers, préservation du contenu, rollback si un déplacement ultérieur échoue).
- `git diff --check` : propre sur les commits `3a1309f`, `5043c7b`, `ce771bb`.
- Non exécuté : XCTest (aucun runner iOS/Xcode), compilation SwiftUI iOS, simulateur, iPhone, réseau Firebase réel, remise de liens e-mail.

## 3. Audit des modules interdits (aucun développement dans cette passe)

| Module | État audité | Remarque / limite | Validation restante |
|---|---|---|---|
| Pocket TTS / moteur neuronal | 🟠 / ⚫ | Branche isolée `candidate/native-neural-voice-20261229` (`fb2d779` d’après `PROJECT-STATE.md`), non incluse dans la candidate standard ; minimum iOS 17, poids modèle lourds non vérifiés. Aucun fichier modifié ici. | Décision propriétaire, taille réelle, compilation et écoute iPhone. |
| Studio multimédia | 🟠 | Import image/vidéo/voix, exports et brouillons existants d’après `PROJECT-STATE.md` ; moteurs génératifs, assemblage/sous-titres et qualité non vérifiés. Aucun fichier modifié ici. | Compilation iOS + recette appareil. |
| Académie et laboratoires | 🟠 | Ateliers adaptatifs, checkpoint quotidien et preuves pratiques présents dans la candidate ; maîtrise fondée sur preuves et validation réelle incomplètes. Aucun fichier modifié ici. | Recette iPhone et validation pédagogique. |
| Second Brain | 🟠 | Capture, notes et liens de décision partiels présents ; couverture complète et export non validés. Aucun fichier modifié ici. | Recette appareil. |
| Espace carrière / portfolio | 🟠 | Objectif de carrière, CV, brouillons et fiches d’entretien présents ; exports et parcours complet non vérifiés. Aucun fichier modifié ici. | Recette appareil et relecture éditoriale. |
| Widgets / Live Activities | 🔵 / 🟠 | Widget Académie et Live Activity présents dans la candidate ; nécessitent IPA signée et appareil. Aucun fichier modifié ici. | Packaging IPA + test verrouillage. |
| VEKAID Connect | 🟠 | Pont/QR/révocation existants ; cycle de session et validation manuelle Windows+iPhone en attente. Aucun fichier modifié ici. | Recette manuelle. |
| Refonte graphique / animations | 🟠 | Non auditée en profondeur ; aucun fichier graphique modifié. | Revue design propriétaire. |

## 4. Risques de conflit avec ChatGPT

Fichiers transversaux modifiés, susceptibles de conflits si la candidate évolue :
- `Sources/VEKAIDNative/NativeOnboardingView.swift` (i18n/accessibilité du setup personnel)
- `Sources/VEKAIDNative/NativeSignInView.swift` (i18n connexion)
- `Sources/VEKAIDNative/NativeEmailAuthView.swift` (i18n/accessibilité e-mail + mapping erreur)
- `Sources/VEKAIDNative/NativeEmailAuth.swift` (mapping `USER_NOT_FOUND`)
- `Sources/VEKAIDNative/NativeAccountSession.swift` (ouverture vérifiée, suppression, marqueur)
- `Tests/VEKAIDNativeTests/NativeEmailAuthTests.swift`, `NativeOnboardingTests.swift`

Fichiers nouveaux isolés (risque de doublon si ChatGPT crée un nom voisin) :
- `NativePersonalSetupCopy.swift`, `NativeAuthCopy.swift`, `NativeAccountFolderStaging.swift`
- `NativeAuthCopyTests.swift`, `NativeAccountFolderStagingTests.swift`
- `firebase/EMAIL-TEMPLATES-DRAFT.md`, `ios-native/DEEPSEEK-STATUS.md`

## 5. Critères en vigueur

Appliquer la règle Windows/WSL en tête de ce registre. Les observations antérieures ne constituent pas une liste de prérequis.

## 6. Mise à jour après push — dérive de la candidate

Après le push de nos commits, `git fetch origin --prune` a montré que `origin/candidate/native-build70-20261229` était passée de `033b97d` à `562fdf6` avec trois commits intermédiaires :
- `da0fd65` — brouillon de candidature portfolio ;
- `424ab13` — intégration des correctifs DeepSeek e-mail/narration (équivalents de `6e0f47f`, histoire réécrite) ;
- `562fdf6` — conservation de l’objectif apprenant + correctif navigation onboarding (inclut `NativeOnboardingView.swift`).

Notre branche reste basée sur `033b97d` + `6e0f47f` et n’inclut pas ces trois commits. Fichiers en chevauchement textuel à réconcilier manuellement avant toute fusion : `NativeAccountSession.swift`, `NativeEmailAuth.swift`, `NativeOnboardingView.swift`, `NativeEmailAuthTests.swift`. Aucun merge n’a été effectué ; la candidate n’a pas été modifiée.

## 12. Revue transversale en lecture seule — Lot 12

Périmètre : diff `bf7becfc330b39e5bf218e0979438d5d64dedfdf` (IPA 69) → `68ac151` (candidate au début de la revue ; 101 fichiers, +9461/−404), widget, Studio et fichiers de livraison inclus. Aucune source candidate modifiée. La candidate a avancé pendant la revue jusqu’à `6d37cb3` (308 fichiers Swift) ; les constats cités ont été revérifiés sur ce snapshot quand indiqué.

### 12.1 Erreurs Swift probables

- `swiftc -parse` : candidate `68ac151` 303 fichiers Swift → exit 0 ; candidate `6d37cb3` 269 fichiers Sources/Tests/HostedTests/App → exit 0 ; HEAD 274 fichiers → exit 0. Aucune erreur de syntaxe.
- Script statique : aucun type de haut niveau dupliqué, aucun `try!`/`as!`/`fatalError`/`TODO` détecté dans les sources candidate.
- Typecheck iOS non exécuté (SwiftUI/UIKit/AVFoundation/ActivityKit absents sous WSL) : des erreurs de typage ou de concurrence restent possibles. Points sensibles examinés, gardés par compilation conditionnelle ou disponibilité : `NativeClientStudio.swift:157-158,437-438,514-515` (`FoundationModels`, iOS 26.0), `NativeSignatureComponents.swift:1135-1136,1150-1151` (iOS 18), `VEKAIDDesign.swift:1004,1016` (feedback iOS 17), `AcademyWidget.swift:96-98` (Live Activity 16.2).

### 12.2 Cible et disponibilité iOS

- Incohérence confirmée : `project.yml:100` (`68ac151` ; `:104` dans `6d37cb3`) donne `INFOPLIST_FILE: AudioBackground.plist` à `VEKAIDInternal`, qui ne contient que `UIBackgroundModes` audio, alors que `PublicApp.plist` porte `NSSupportsLiveActivities` (:5), `NSLocalNetworkUsageDescription` (:8), `NSBonjourServices` (:10), `CFBundleURLTypes` et le schéma `vekaid-academy` (:12-15 ; `vekaid-briefing` ajouté dans `6d37cb3`). La cible interne perd Live Activities, description Bonjour et schéma d’URL ; la cible publique `VEKAID` embarque `AcademyWidget` (`project.yml:14`) et utilise `PublicApp.plist` (:25).
- Déploiement iOS 16.0 (`project.yml:3-4`). Tous les usages d’API post-16 repérés sont sous `@available`/`#available`/`#if canImport` ; aucun défaut de disponibilité confirmé statiquement, compilation non exécutée.

### 12.3 Navigation et accessibilité

- `NativeClientStudio.swift:413` (`68ac151`) : bouton corbeille des sous-titres (`Button … Image(systemName: "trash")`) sans `.accessibilityLabel`, donc non nommé pour VoiceOver. Corrigé dans `6d37cb3` (`Label(t("Supprimer", "Delete"), systemImage: "trash")`, ligne 594). Les autres boutons icônes suspects du scan sont nommés ou décoratifs (`NativeBriefingView.swift:686,692`, `NativeOnboardingView.swift:427`, `RootView.swift:691`).
- Widget Académie : `AcademyWidget.swift:106-108` ouvre `vekaid-academy://practice/<id>` ; `DailyPracticeRoute` valide strictement le format et l’identifiant, `RootView.swift:97-99` route l’URL, la feuille est présentée en `RootView.swift:176-187`. Si l’URL arrive avant la fin de l’onboarding ou de la connexion, la feuille n’apparaît qu’après l’entrée (état conservé, non testé sur appareil).
- Limite de contenu du widget : `AcademyWidget.swift:29-32` ne lit que `Academy-practice-v1.json` (175 questions FR/EN) alors que l’app charge aussi `Academy-practice-v2.json` (`AcademyPracticeBank.swift:183-186`). Pas de bug, mais tirage widget limité au socle v1.
- `NativeClientStudio.swift:301` (`68ac151`) : texte de script en `.font(.system(size: 36))` fixe, sans mise à l’échelle Dynamic Type — risque d’accessibilité P2.
- Navigation, VoiceOver, gestes, RTL et tailles d’écran réels non testés.

### 12.4 Rapprochement registre ↔ preuves ↔ lacunes

- Cohérence : ce registre (§0 lots 1-11) marque le code livré non exécuté sur iOS et ne revendique aucun test Xcode/iPhone ; `PROJECT-STATE.md:38` indique de son côté « No Swift compiler... No simulator, full regression suite, device run, or IPA compilation was launched ». Aucune preuve n’est surestimée.
- Preuves réelles distinguées :
  - vérifié statiquement : revue de code, scripts d’audit, `git diff --check`, SHA-256, `py_compile` de `check-academy-extension.py`, `device_auth.py`, `check-ipa-brand.py`, `node --check scripts/briefing-world.cjs` ;
  - exécuté sous Windows/WSL : `swiftc -parse` ciblé/global, harnais Swift purs (`BRIEF_COPY_OK`, `BRIEFING_LOT6_OK`, `SECOND_BRAIN_LOT7_OK`, `ACADEMY_LOT8_OK`, `DIAGNOSTICS_LOT9_OK`, `CONNECT_LOT10_OK`, `ATTACHMENTS_LOT11_OK`) ;
  - non exécuté sur iPhone : compilation/typecheck SwiftUI iOS, XCTest, simulateur/appareil, Firebase réel, Keychain/Bonjour, OCR PDFKit/Vision, export AVFoundation, Live Activity, test Windows réel du ZIP Connect.
- Lot 12 : les 5 points sont traités par revue statique et documentation uniquement.

### 12.5 Risques résiduels et preuves Windows/WSL par priorité

- P0 — aucun défaut bloquant confirmé statiquement ; absence de validation iOS = limite factuelle, pas preuve de succès.
- P1 — aucune compilation Xcode/typecheck SwiftUI ; cible interne sans plist public (widget, Bonjour et liens profonds non validables dans cette variante) ; FR/EN résiduels dans les fichiers modifiés (63 fichiers source changés ; ex. `NativeLearnerProfile.swift` 72 motifs, `NativeCareerGoalView.swift` 49) : les 16 langues ne sont pas complètes hors tables ciblées.
- P1/P2 — accessibilité : corbeille Studio corrigée dans `6d37cb3` mais non revérifiée sur appareil ; texte Studio à taille fixe ; aucun test VoiceOver/Dynamic Type/RTL.
- P2 — widget limité au pack v1 ; comportements OCR/AVFoundation/PDFKit/Live Activity/Bonjour/Keychain non exécutables localement.
- Livraison vérifiée : `downloads/VEKAID-Connect-1.2-RC.zip` SHA-256 `706dda6469569aaf700038c93b7022f11f88e6536829bd19a2db3750e667a06f` identique au `.sha256` ; `tools/Connect-Windows.ps1` embarqué identique au bit près à la source `68ac151` (UTF-8 BOM) ; `docs/CONNECT-WINDOWS-RC.md` rappelle qu’aucun test Windows réel ne peut être déduit de l’archive ; workflow build 70 (`device_version=70`, `VEKAID_DEVICE_BUILD` exporté) vérifié statiquement ; `AcademyWidget/Info.plist` valide (`com.apple.widgetkit-extension`), `project.yml` copie `Academy-practice-v1.json`, JSON FR/EN à 175 questions. Non exécuté : build IPA, CI/dépôt, test Windows réel.
