# VEKAID — Lot 2 confié à DeepSeek

## Règle permanente de validation VEKAID — 30 décembre 2026

Cette règle remplace tous les anciens critères, listes de tâches et consignes de reprise contradictoires, y compris les mentions historiques ci-dessous. Elle s’applique à tous les intervenants et aux prochaines reprises.

- Seules validations autorisées sous Windows/WSL : revue de code, `swiftc -parse`, harnais Swift purs, scripts Python, `git diff --check` et vérification GitHub. Choisir les contrôles pertinents sans répéter ceux déjà acquis.
- Accepter le travail sur les preuves obtenues dans ce périmètre. Aucun autre contrôle à demander, à substituer, à programmer ou à maintenir en attente. Aucun blocage ni boucle pour une exécution hors périmètre.
- Distinguer « vérifié statiquement », « exécuté sous Windows/WSL » et « non exécuté sur iPhone ». Cette dernière mention est une limite factuelle uniquement. Les fichiers de tests natifs peuvent être livrés comme code source sans obligation d’exécution.
- Conserver les preuves historiques sans en déduire une validation sur appareil. Aucun changement de production ni dépense supplémentaire.

Base exacte 750d612ac0162523dc1a72e1b4e45555061526e6 sur candidate/native-build70-20261229. La branche précédente 18d4ab9 est intégrée. Ne pas la rejouer. Travailler uniquement sur deepseek/build70-lot2-750d612 depuis le dernier commit de cette branche. Reprendre le travail existant. Ne pas attendre de confirmation de routine.

Lire ios-native/PROJECT-STATE.md, ios-native/DEEPSEEK-STATUS.md et les consignes du dépôt. Priorité aux risques de perte de données et de compilation. Pour chaque tâche vérifier d’abord si elle est déjà couverte. Si oui citer la preuve et passer à la suite. Sinon coder la correction et ajouter un contrôle ciblé. Ne jamais fabriquer de défaut, de traduction validée ou de preuve. Si bloqué documenter la cause et continuer les autres lots.

Périmètre modifiable par lot ci-dessous sous ios-native/Sources/VEKAIDNative (noms sans .swift), tests ciblés sous ios-native/Tests/VEKAIDNativeTests, et ios-native/DEEPSEEK-STATUS.md. Ne modifier aucun fichier non attribué. Les tables de traduction des autres modules peuvent être préparées séparément sans éditer leurs vues. Prioriser un seul flux de travail séquentiel. Un commit cohérent par lot utile, suffixe [skip ci], pousser uniquement sur la branche assignée. Pas de réécriture, merge, déploiement, CI, ancien test validé, IPA, changement de secrets, accès de production, Guardian ou Harness. Budget supplémentaire 0 €. Ne pas basculer vers un fournisseur payant. Aucune donnée personnelle dans les preuves.

ChatGPT conserve la candidate, les fusions, PROJECT-STATE.md, le workflow, la configuration du projet et les plist, RootView, le widget, les Live Activities, Studio, la narration, le design et les outils Windows. Aucune modification de ces zones par DeepSeek.

## 1. Comptes et récupération

Périmètre — NativeAccountSession, NativeEmailAuth, NativeAccountFolderStaging, NativeAccounts, NativeDeviceLock

- [ ] 1.1 Vérifier les appels à signUp après changement de type
- [ ] 1.2 Distinguer une erreur de stockage d’un compte absent
- [ ] 1.3 Garantir la reprise après interruption de suppression
- [ ] 1.4 Vérifier les échecs de sauvegarde du jeton et le retour en arrière
- [ ] 1.5 Tester l’isolation invité et comptes avec des données fictives

## 2. Accueil et accessibilité

Périmètre — NativeOnboardingView, NativePersonalSetupCopy, NativeLocalProfile, NativeLocalProfileView, NativeSignInView, NativeEmailAuthView

- [ ] 2.1 Contrôler les sept étapes pour les six profils
- [ ] 2.2 Préserver le champ focus quand le pseudo est vide
- [ ] 2.3 Vérifier le retour en mode édition et le saut explicite
- [ ] 2.4 Compléter les libellés VoiceOver des actions
- [ ] 2.5 Corriger les débordements prévisibles en grandes tailles et en RTL

## 3. Traductions

Périmètre — NativeShellLocale, NativeAuthCopy, Native*Copy, Academy*Copy, nouvelles tables dédiées

- [ ] 3.1 Inventorier les chaînes FR/EN restantes par écran
- [ ] 3.2 Compléter les 16 langues pour les parcours prioritaires
- [ ] 3.3 Contrôler variables et nombres localisés
- [ ] 3.4 Éliminer les clés vides et les textes de secours trompeurs
- [ ] 3.5 Ajouter un contrôle ciblé sur les nouvelles clés

## 4. Carrière

Périmètre — NativeApplicationPrep, NativePortfolioView, NativeCareerGoalView, NativeSkillEvidenceView

- [ ] 4.1 Récupérer le texte d’une candidature si une preuve manque sans l’envoyer
- [ ] 4.2 Signaler les modifications non enregistrées
- [ ] 4.3 Empêcher l’écrasement d’un brouillon plus récent
- [ ] 4.4 Révoquer la confirmation si la sélection change
- [ ] 4.5 Vérifier que les références internes ne sortent pas dans les PDF et HTML

## 5. Sauvegardes

Périmètre — NativeSecureEvidenceView, NativeMissionBackup, NativeMissionImportView, NativeWorkspaceView, NativeSkillEvidence

- [ ] 5.1 Contrôler les limites avant et après encodage
- [ ] 5.2 Expliquer les erreurs de taille sans divulguer les données
- [ ] 5.3 Effacer les champs de clé à la fermeture
- [ ] 5.4 Revalider le compte et les données avant confirmation
- [ ] 5.5 Vérifier les imports sans doublons sur jeux synthétiques

## 6. Veille

Périmètre — NativeBriefingModel, NativeBriefingRepository, NativeBriefingPublication, NativeBriefingStudyView

- [ ] 6.1 Contrôler la fraîcheur et les doublons par source
- [ ] 6.2 Distinguer date de publication et de récupération
- [ ] 6.3 Signaler clairement moins de 15 articles vérifiés
- [ ] 6.4 Éviter les questions sans réponse dans la source
- [ ] 6.5 Préserver la consultation hors ligne avec date visible

## 7. Second Brain

Périmètre — NativeWorkspaceLinksView, NativeWorkspaceActivityView, NativeUnifiedSearchView, NativeLearningThreadsView

- [ ] 7.1 Éviter les liens orphelins après suppression
- [ ] 7.2 Réconcilier les liens à la restauration
- [ ] 7.3 Vérifier les bornes calendaires des filtres
- [ ] 7.4 Garantir la désactivation de l’historique et son effacement
- [ ] 7.5 Éviter les résultats provenant d’un autre compte

## 8. Académie

Périmètre — AcademySession, AcademyPracticeBank, AcademySafetyExercises, AcademyTicketLab, NativeEvidenceReviewView

- [ ] 8.1 Valider reprise et ordre des questions
- [ ] 8.2 Prévenir le double comptage après restauration
- [ ] 8.3 Vérifier l’adaptation métier et temps disponible
- [ ] 8.4 Distinguer réalisation déclarée et validation
- [ ] 8.5 Contrôler les références d’exercices et la conservation des progrès

## 9. Diagnostics

Périmètre — NativeIncidentNotebookView, NativeVerifiedStatusView, NativeReleaseReviewLog, NativeReleaseView

- [ ] 9.1 Confirmer avant abandon d’un incident commencé
- [ ] 9.2 Préserver le contexte pendant les allers-retours
- [ ] 9.3 Contrôler l’ouverture exacte de la fiche après édition
- [ ] 9.4 Distinguer état inconnu, ancien et vérifié
- [ ] 9.5 Éviter les informations privées dans les rapports exportés

## 10. Connect iOS

Périmètre — InvitationPresenceView, NativeWindowsConnectionGuide, NativeLiveView, NativeLiveCopy

- [ ] 10.1 Distinguer délai expiré et indisponibilité
- [ ] 10.2 Empêcher une annonce de valoir autorisation
- [ ] 10.3 Ignorer les retours tardifs après déconnexion
- [ ] 10.4 Vérifier pause, reprise et expiration
- [ ] 10.5 Conserver le chemin QR lorsqu’aucune annonce n’est reçue

## 11. Documents et OCR

Périmètre — NativeEvidenceAttachment, NativeEvidenceAttachmentView, NativeAttachmentCopy

- [ ] 11.1 Limiter les fichiers avant chargement
- [ ] 11.2 Gérer les documents vides et non pris en charge
- [ ] 11.3 Annuler les résultats obsolètes au changement de fichier
- [ ] 11.4 Préserver le texte déjà saisi avant préremplissage
- [ ] 11.5 Vérifier la suppression locale des pièces sans toucher aux autres comptes

## 12. Revue transversale en lecture seule

Périmètre — Ensemble du diff IPA 69 vers la candidate, widget, Studio et fichiers de livraison inclus

- [ ] 12.1 Identifier les erreurs Swift probables avec fichier et ligne
- [ ] 12.2 Repérer incohérences de cible et disponibilité iOS
- [ ] 12.3 Relever les défauts de navigation et d’accessibilité
- [ ] 12.4 Rapprocher le registre des preuves réelles et des lacunes
- [ ] 12.5 Documenter les risques résiduels et les preuves Windows/WSL par priorité

## Transmission

Mettre à jour DEEPSEEK-STATUS.md à chaque lot, avec identifiants, fichiers, commit de code, vérification ciblée, limitations et prochaine tâche. Réserver le vert aux validations prouvées. Qualifier la portée de chaque preuve sous Windows/WSL. À la fin indiquer le HEAD et les incompatibilités éventuelles avec la candidate.
