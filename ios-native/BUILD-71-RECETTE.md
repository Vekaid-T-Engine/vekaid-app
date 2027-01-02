# Recette Build 71 après IPA 70

Base 65b8ee0b7320d36b8679f680280804952cb4b462. Observations issues de la passation écrite. Numérotation de travail pour les groupes 02–04 et 07–12, sauf 09 et 12 explicitement identifiés. Aucune nouvelle observation iPhone. Les critères décrivent des scénarios à vérifier.

|Retour|Observation|Cause ou hypothèse|Correction et fichiers|Critère de recette|Preuve ou commit|État et limites|
|---|---|---|---|---|---|---|
|IPA70-01|Fonds disparates|Harmonisation incomplète|VEKAIDDesign.swift et NativeSignatureComponents.swift déjà modifiés avant cette passe|Comparer démarrage, compte, cinq onglets et modules, mouvement réduit inclus|4b65ee96, 82f55597|Partiel, pas de nouvelle photo|
|IPA70-02|Courriels en spam et lien brut|Délivrabilité et domaine non établis|NativeEmailAuth.swift envoie déjà X-Firebase-Locale. Aucun changement DNS ou modèle|Vérifier en-têtes, expéditeur, langue, lien expiré et renvoi sur une vraie boîte|Lecture source|Ouvert, configuration Firebase et DNS non vérifiée|
|IPA70-03|Google sans identité et disponibilité Apple|NativeSignInView.swift affiche un libellé Google sans logo|Aucun changement des fournisseurs|Ressource officielle et connexion réussie, Apple conditionné aux capacités|Lecture source|Ouvert|
|IPA70-04|Mot de passe contraignant|NativeEmailAuth.swift impose 15 caractères au minimum|Conserver le seuil pour le facteur unique|Inscription et récupération sans divulgation de compte|NIST SP 800-63B §3.1.1.2|Décision sécurité, ergonomie ouverte|
|IPA70-05|Home trop similaire selon le métier|Raccourcis insuffisants selon la recette|Aucune réorganisation globale|Comparer ordre et première action pour six profils et deux temps disponibles|Recette IPA 70|Ouvert|
|IPA70-06|Réglages photo loin du résultat|Aperçu et réglages défilaient ensemble|NativeClientStudio.swift, aperçu fixe limité à 1024 px, outils horizontaux, valeur et curseur, comparaison, historique de 20 retouches|Modifier puis annuler, comparer et exporter JPEG et PNG. Vérifier petit écran et orientation|076de644|Partiel, zoom, déplacement et vignettes à faire|
|IPA70-07|Storyboard trop manuel|Création vide|NativeStudioStoryboard.swift, modèle éditable de six plans de cinq secondes|Créer et réordonner les six scènes en conservant 30 s|a368725b|Partiel, aucun média fourni|
|IPA70-08|Vidéos grisées|Shortform accepte plainText, Video accepte movie. Sélecteur observé non confirmé|NativeClientStudio.swift, libellés spécialisés et accès au montage depuis Shortform|Ouvrir un texte puis une vidéo avec les deux actions distinctes|3389847e|Partiel, pas de liaison par plan|
|IPA70-09|Logo au retour|RootView réactivait shouldReplay après arrière-plan|RootView.swift, première activation du processus uniquement, interruption au départ. Verrouillage conservé|Alterner dix fois entre Studio et une autre app, vérifier clavier, verrou et position|dca71285|Partiel, reprise après destruction système non garantie|
|IPA70-10|Save peu lisible|Validation sans confirmation dans la liste|NativeStudioStoryboard.swift et NativeAccounts.swift, bouton accentué, titre confirmé et récupération par espace|Quitter avant validation, reprendre puis enregistrer, changer de compte, vérifier isolation|d3925aa3, a368725b|Partiel, une création en cours par espace, limite 400 000 octets par copie, conflits à vérifier|
|IPA70-11|Pas de continuité du montage|Plan indépendant des clips|NativeClientStudio.swift clarifie seulement le chemin vidéo|Associer les six médias, prévisualiser, synchroniser puis exporter MP4 et SRT|3389847e|Ouvert pour projet unifié|
|IPA70-12|IA hors sujet et proposition perdue|Annulation vidait aussi une réponse terminée. Capture comme déclencheur non prouvée|NativeAccounts.swift et NativeClientStudio.swift, suggestion persistante distincte, partage et ajout sans troncature du brouillon|Interrompre après génération, rouvrir, partager, ajouter puis vérifier l’autre compte|d3925aa3, 3389847e|Partiel, pertinence et Markdown restent ouverts|
|IPA70-13|Anglais résiduel|Couverture incomplète|Aucune passe exhaustive, nouveaux textes surtout FR/EN|Relire Release et les 16 langues, VoiceOver et grandes tailles|Recette IPA 70|Ouvert|
|IPA70-14|Sécurité ouvre du noir, veille trop spécialisée|cyberSwitch exposait une route interne refusée par NativeInternalSpace|NativeIntelligenceHub.swift et RootView.swift, accès public Academy cybersécurité et repli explicite sans ouvrir les audits|Profil cyber, ouvrir les leçons, revenir à Intel, vérifier restrictions et diversité des 15 sujets|164d73b5, dca71285|Partiel, édition et images non corrigées|
|IPA70-15|Connect Windows bloqué|Script non signé selon le retour, politique exacte inconnue|NativeWindowsConnectionGuide.swift pointe sur RC 1.2, aucun contournement|Installer sans commande, coupler par QR, révoquer et vérifier confidentialité|Lecture guide|Ouvert, reprise temporaire lot 10, aucun binaire produit|
|IPA70-16|Release sans résultat clair|Checklist insuffisante|Aucune modification|Produire une preuve utile par étape sur un projet réel|Recette IPA 70|Ouvert|
|IPA70-17|Question widget ouvre Home|Perte possible du State à la reconstruction de RootView|RootView.swift, URL publique validée par scène, présentation dans les onglets après entrée, acquittement à apparition|Comparer ID du widget et question à froid, à chaud et après authentification. Vérifier galerie de veille|98aa410c|Partiel, URL émise et installation non observées|
|IPA70-18|Second Brain peu différencié|Parcours de réutilisation insuffisant|Aucune modification|Capturer une source, retrouver et utiliser dans une mission|Recette IPA 70|Ouvert|
|IPA70-19|7/7 sans bilan|Compteur de réponses uniquement|NativeSkillEvidenceView.swift, rôle local, trois critères explicites, relance, bilan par question et comparaison avec une version précédente|Changer de rôle, répondre, évaluer, réessayer et comparer. Vérifier isolation|4e6eecb4|Partiel, sans note automatique, offre, voix et liens pédagogiques à faire|

## Portée des preuves

Six sources Swift relues à l'identique sur GitHub au commit 4e6eecb4ce6a085898f030bd61cd5df58e654545. Pas de blancs finaux dans ces six fichiers. Accès WSL refusé, aucune analyse swiftc, compilation ni exécution sur appareil. Code et raccordement vérifiables par lecture seulement. Parcours, résultat, persistance, gestion des erreurs et accessibilité restent à confirmer en usage pour chaque ligne. Les projets validés restent distincts des copies de récupération. Le modèle de storyboard ne produit pas de vidéo.

## Principes utilisés

- [SwiftUI ScenePhase](https://developer.apple.com/documentation/swiftui/scenephase) et [lancement](https://developer.apple.com/design/human-interface-guidelines/launching) pour limiter l’introduction et séparer interruption et suppression.
- [Lightroom mobile](https://helpx.adobe.com/lightroom/mobile/get-started/gesture-controls-in-lightroom-for-mobile.html) pour la comparaison par maintien. L’export utilise le traitement existant indépendamment de la réduction de l’aperçu.
- [Préparation aux entretiens Google](https://grow.google/grow-your-career/articles/interview-tips/) pour relier chaque réponse à une situation, une action et un résultat vérifiable.
- [NIST SP 800-63B](https://pages.nist.gov/800-63-4/sp800-63b.html) pour le facteur unique. [Identité Google](https://developers.google.com/identity/branding-guidelines) à appliquer avec le logo officiel.

## Suite de la recette du 31 décembre 2026

Cette mise à jour complète le tableau initial. [Diff des 35 commits Swift](https://github.com/Vekaid-T-Engine/vekaid-app/compare/e70deb19702633a6605f29f12db44a989bcdf195...dc86531a5e0d83b568fd412a4b230dcb824b0735). Les preuves portent sur le code relu sur GitHub. Aucun résultat de recette iPhone n’est déduit de cette revue.

| IPA70 | Modification sur la candidate | Vérification encore ouverte |
| --- | --- | --- |
| 01, 09 | Acquis de démarrage conservé. Aucun mirage ajouté. | Vérifier les fonds des écrans secondaires, le dock et la réduction des animations. |
| 02, 04 | Règles de mot de passe conservées. Aucun changement de domaine, de DNS ou de modèle Firebase en production. | Réception réelle, identité de l’expéditeur et lien de récupération sur appareil. |
| 03 | 7e6bec59, [ressource officielle Google](https://github.com/google/GoogleSignIn-iOS/blob/e4e0bb27a7622c07f03da2ae714653b39246483b/GoogleSignIn/Sources/Resources/google@3x.png) sans recoloration. | Vérifier contraste, taille et disponibilité des fournisseurs selon signature. |
| 05 | 9cf48885, Home ordonne les sections selon métier, temps, niveau, objectif et intérêts. | Comparer deux profils après le guide, vérifier l’absence de doublon et l’accès à toutes les sections. |
| 06 | 85e3c084, agrandissement 1–5×, déplacement, comparaison et miniatures Core Image. | Contrôler gestes, annulation et export avec la limite existante de 3 072 px. |
| 07, 10, 12 | a867f3cf et cd6de757, proposition ou brouillon Shortform vers un nouveau scénario, une ligne par plan, jusqu’à 40. Brief de 6 500 caractères maximum. | Vérifier le refus hors limites, la pertinence des propositions et la préservation des brouillons. |
| 08, 11 | 76082c2a, eb1283b7, 4d9f9949, 494f514e, 6e802eb9 et 9fe825a3. Depuis le plan enregistré, import Photos ou Fichiers, coupe, ordre, voix locale, volumes par clip, textes modifiables, aperçu, MP4 et SRT séparé. | Rouvrir le projet, changer de compte, vérifier la synchro après coupe et permutation. Six vidéos de même géométrie, 200 Mo chacune, 500 Mo et dix minutes au total. Voix de 50 Mo au plus dès le début. Un sous-titre par clip. Montage libre temporaire. |
| 13, 16 | aea00dbe, 395cc6df et 6a0a9fc3. Étapes de livraison, projet, plateforme, version, décisions manuelles et rapport partageable vers Second Brain. | Vérifier la dernière décision par étape et les langues restantes. Aucun dépôt automatique en boutique. |
| 14 | 02a83eb6, alternance des thèmes disponibles et couverture associée au premier sujet. | Contrôler la diversité à la collecte et les photographies. Le tri seul ne crée aucune source. |
| 15 | a29fea26, cc74b015 et d8a8f7fe, QR depuis le guide, confirmation explicite, délai de 20 s et déconnexion des réponses tardives. | Valider le parcours Windows sans commande répétée. Le blocage du paquet non signé reste ouvert. |
| 17 | Routage widget du lot précédent préservé. | Vérifier la destination après authentification, les Live Activities et le programme Academy. |
| 18, 19 | ac8e37a8 et 3e007ceb, filtres et compteurs par origine, modèle de décision, exercice sur critère manquant, lien Academy et sauvegarde sans réponses privées. | Vérifier les notes après changement de compte, la pertinence pédagogique et le bilan. L’analyse repose sur l’auto-évaluation. |

### Reprise DeepSeek sur la seule candidate

- Lot 9, 6dd1c13a. Le carnet d’incidents demande confirmation en cas de saisie non enregistrée et reprend l’identifiant sauvegardé.
- Lot 10, voir 15. Lot 11, a0394ba3. Annulation à la fermeture, contrôle de l’archive et rejet des anciens résultats OCR.
- Lot 12 ouvert. La revue de sources ne certifie ni la compilation ni les comportements sur appareil. La narration naturelle, le parcours Academy complet et les traductions restent à approfondir.

### Rapprochement après évolution de la branche DeepSeek

La branche est passée de 9d381373 à [0b2350be](https://github.com/Vekaid-T-Engine/vekaid-app/commit/0b2350bef11bfea08c76e2fc99bfdd0466977215) pendant la passe. Les onze fichiers source concernés ont été comparés et intégrés sélectivement sur la candidate. Aucune écriture sur la branche source.

- Lot 9, 2776396b et d20013ca. Observations datées, disponibilité, rapport et brouillon d’incident avec conservation de la protection à la fermeture.
- Lot 10, c4d1fdaa, abd26a5f, 53eae5a8 et ed682e6f. Politique de rafraîchissement, invalidation des requêtes, délai explicite et distinction entre détection locale et association. Le QR du guide et la confirmation sont conservés.
- Lot 11, 03e0305d, c352b5ef et 3d75e67c. Messages d’import, contrôle de taille, identification de la pièce et annulation des opérations à la fermeture. L’archive est relue avant l’affichage du texte.
- Lot 12, [revue source](https://github.com/Vekaid-T-Engine/vekaid-app/blob/0b2350bef11bfea08c76e2fc99bfdd0466977215/ios-native/DEEPSEEK-STATUS.md). Les résultats de syntaxe antérieurs ne s’appliquent pas à cette candidate. Les réserves de traduction, d’accessibilité et de fonctionnalités du widget restent ouvertes.
- Release, 7778b398 et e28e9f16. Le parent garde le brouillon de recette en mémoire pendant la navigation. L’export de checklist exclut les notes.
- Narration, bf3aa4c9 et dc86531a. Lecture à partir d’une section avec conservation des repères de surlignage et de progression. Menu traduit en 16 langues. La qualité dépend des voix installées.

Relecture à dc86531a sur GitHub des 21 fichiers Swift du diff. Aucun marqueur de conflit, égalité du nombre d’accolades ouvrantes et fermantes et des directives #if et #endif par fichier. Ces contrôles textuels ne vérifient ni syntaxe ni typage. Aucun ancien test, simulateur, build Xcode ou IPA.

### Veille indépendante de la candidate

Le [journal initial](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52766923265) ne contient pas les identifiants perdus. Les récupérations [36](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52856792227) et [37](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52877936101) identifient un autre rejet, du balisage dans le corps de la section 0 pour GHSA-764j-84wf-2r33. Cette référence identifie l’article, sans prouver qu’elle avait été modifiée.

Sur main, 904c48e2 sépare le résumé anglais du texte français. 31777b07 localise le gabarit exact et isole le code en ligne. Contrôle Python 3.14 sous Windows avec fonctions de traduction simulées, vérifiant le gabarit, la version, le code en ligne, le diagnostic par bloc et le refus du balisage. La [récupération 38](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52878681906) a validé et réutilisé 14 traductions sans les recalculer.

Le run 38 a refusé du code en ligne modifié sur GHSA-fqqw-8w82-9whr / CVE-2026-162103, section 0, bloc anglais 4. La protection initiale excluait certains caractères et espaces admis par le validateur. Le [correctif d30790b8](https://github.com/Vekaid-T-Engine/vekaid-app/commit/d30790b861fc2ecd4e0f14fa33cd7b305fb991d5) utilise le même motif pour les deux. Sept cas synthétiques supplémentaires sous Python Windows ont conservé les expressions, et le balisage interdit reste rejeté. [Exécution de récupération 39](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52879083505), résultat consigné séparément dans PROJECT-STATE.md.

### Compléments Studio et entretien

- IPA70-11, [559dfa3f](https://github.com/Vekaid-T-Engine/vekaid-app/commit/559dfa3f7924850a836596af929b75433eea9dc9). Accès au début du clip dans le lecteur selon l’ordre et les coupes, partage groupé des deux fichiers quand le SRT existe. Les partages séparés restent disponibles.
- IPA70-19, [5ca13255](https://github.com/Vekaid-T-Engine/vekaid-app/commit/5ca132558feaa62417e0975763f0cd0cbf0cf5af). Indices locaux de formulation sur longueur, place de l’équipe, répétition entre questions ou avec la version précédente. Ces heuristiques ne jugent ni la véracité ni les compétences. Aucune réponse privée n’est envoyée.
- Relecture des deux sources à 559dfa3f, mêmes contrôles textuels sans anomalie. La capacité de la destination de partage à accepter deux fichiers n’est pas vérifiée.

## 31 décembre 2026 — rapprochement fonctionnel après b3bed6e2

[Diff de cette passe](https://github.com/Vekaid-T-Engine/vekaid-app/compare/b3bed6e2522d7d6586d61719d35654145981d614...a6cb1106724c9762e96d7fd596052956dcda3760). Les numéros ci-dessous reprennent les 19 observations IPA70. Les preuves sont des lectures des sources GitHub et des contrôles ciblés sous Windows. Aucune exécution sur iPhone.

| IPA70 | Évolution | Limite ou point de recette |
| --- | --- | --- |
| 01, 09 | 0f50878e, 927080c7. Graphite et bleu titane sur le widget Academy, contraste et libellé de progression. Comportement du logo conservé. | Fonds secondaires et dock à harmoniser. Vérifier le retour au premier plan et les grandes tailles. |
| 02, 03, 04 | ab6ef7e6, c4aef685. Une erreur de consultation du compte interrompt la consommation du lien à usage unique. Retour à la connexion avec adresse préremplie en cas de session expirée. Champs sensibles nettoyés. Logo Google et règles de mot de passe conservés. | La console Firebase exige la validation en deux étapes. Aucun changement de modèle, d’expéditeur, de sécurité ou de DNS. Délivrabilité et connexion Apple non établies. |
| 05, 17 | 47c974df, 927080c7. Home consomme les destinations de veille et d’activité Academy après le parcours d’entrée. L’activité ouvre l’onglet sans vider sa pile. 3822c1ea, 0f50878e ajoutent le pack v2 au widget, avec exercice puis explication sur le grand format. | Le lien d’activité ne recrée pas une session disparue. Le widget conserve les contenus FR/EN. Ordre des six profils acquis, comparaison visuelle ouverte. |
| 06 | 333068f5. Rétablissement après annulation, zoom réglable avec VoiceOver et barre défilante. | Nouveau réglage ou import efface la pile de rétablissement. Contrôler gestes, orientation et export. |
| 07, 08, 10, 11, 12 | 5a537fdc, 07f95542, 0eeae8c4, aa0c7a4b et 5ee908c8. Génération locale de voix depuis les sous-titres, ordre du plan récupérable, contrôle des clips orphelins et absents avant export, reprise d’un texte de plan après confirmation. Le lecteur, les sauts et le SRT utilisent les intervalles insérés dans la composition. | 40 clips par storyboard, 6 en montage libre. Limites inchangées de 200 Mo par clip, 500 Mo et 10 min avant découpe. Même géométrie requise. La voix continue ne reproduit pas les blancs entre clips. Recréer la voix après modification. SRT séparé. Pertinence des générations et rendu non mesurés. |
| 13, 16 | 7a4f062e, c06e3cb0. Le rapport partageable exclut le nom de projet et les notes libres. La copie locale dans Second Brain conserve le titre de projet. Le bilan par version retient la dernière décision de chaque étape et cible d’abord les anomalies. | Les acceptations restent manuelles. Les libellés d’étapes couvrent 16 langues, d’autres textes restent FR/EN. |
| 14 | 50df4c9c. Filtre de provenance Dot indépendant du filtre technologique. Seule l’édition entière vise 15 articles. Photos existantes réaffectées par thème. | Sélection toujours technique. Aucune nouvelle source ou photo ajoutée. Aucune modification du moteur de publication ou des missions Dot. |
| 15 | 87ce2994, 9787f5c8, a6cb1106. Isolation des retours de l’ancien PC, hôte visible avant association, reprise de clé au premier plan, lien et étapes d’installation partageables avec empreinte du ZIP, aide à la reconnexion. | Les deux fichiers de somme publiés indiquent la même empreinte. Aucun essai Windows réel, aucune modification du PC. La RC 1.2 reste non signée. |
| 18, 19 | 326a9002. Une note sauvegardée, notamment un exercice d’entretien, ouvre l’éditeur de mission de Home. Identifiant stable par note, contrôle de compte et de version au moment de créer. | Au-delà de 4 000 unités UTF-16, le titre seul est proposé et l’utilisateur est prévenu. Pas de synchronisation automatique des modifications. L’analyse d’entretien reste indicative. |

### Preuves de rapprochement DeepSeek

[Passation des 12 lots](https://github.com/Vekaid-T-Engine/vekaid-app/blob/0b2350bef11bfea08c76e2fc99bfdd0466977215/ios-native/DEEPSEEK-STATUS.md) et [60 points du mandat](https://github.com/Vekaid-T-Engine/vekaid-app/blob/0b2350bef11bfea08c76e2fc99bfdd0466977215/ios-native/DEEPSEEK-LOT-2.md). Base commune 945197d2, lots 1 à 7 dans l’historique commun. Les sept commits signalés sont la dernière série après 9d381373. Le diff entier depuis la base commune comporte neuf commits. Le lot 12 est une revue de sources. Les 60 points du mandat ne constituent pas 60 validations sur appareil.

Avant cette passe, les 40 commits précédents avaient déjà rapproché les onze sources des sept derniers commits, avec une omission dans le rapport Release. Le lot 8 avait été repris auparavant. Restes intégrés ici sans fusion globale :

- Confidentialité du rapport Release et contrat du brouillon repris en 7a4f062e. Les champs plateforme, étape et projet du Build 71 sont conservés.
- Sources de tests Diagnostics, Connect et pièces jointes ajoutées en 57a9f073, f867f5bb et 9bcb3fcd. Complément de NativeEvidenceAttachmentTests repris en 3bdd6a6b. Aucun XCTest exécuté.
- Comparaison des blobs au HEAD de code a6cb1106, hors registre DeepSeek. 13 identiques et 9 adaptés. Les suffixes .swift sont omis ci-dessous.
- Identiques : AcademyPracticeBank, AcademySession, AcademyTicketLab, InvitationPresenceView, NativeAttachmentCopy, NativeAttachmentLot11Tests, NativeConnectLot10Tests, NativeDiagnosticsLot9Tests, NativeEvidenceAttachment, NativeEvidenceAttachmentTests, NativeEvidenceReviewView, NativeLiveCopy, NativeVerifiedStatusView.
- Adaptés : AcademyLot8Tests, AcademySafetyExercises, NativeEvidenceAttachmentView, NativeIncidentNotebookView, NativeLiveView, NativeReleaseReviewLog, NativeReleaseView, NativeSkillEvidenceView, NativeWindowsConnectionGuide. Motifs principaux : compatibilité des références Academy historiques, profil et bilan d’entretien, conservation des brouillons, association QR, annulation OCR, gestion de la livraison.
- Harnais historiques consignés dans la passation : BRIEF_COPY_OK, BRIEFING_LOT6_OK, SECOND_BRAIN_LOT7_OK, ACADEMY_LOT8_OK, DIAGNOSTICS_LOT9_OK, CONNECT_LOT10_OK et ATTACHMENTS_LOT11_OK. Portée limitée aux versions et règles effectivement couvertes. Aucun harnais relancé et aucune extrapolation aux vues adaptées.

### Contrôles nouveaux

- Python Windows, 505 identifiants distincts alignés dans les deux banques FR/EN. Les 505 positions du cycle donnent 505 questions différentes. Contrôle du calcul, sans lancement de l’extension.
- Python Windows, 160 libellés Release et 64 libellés Connect non vides pour les 16 langues. Le premier contrôle de QR a été ajusté pour reconnaître 二维码 en chinois simplifié. Ces contrôles ne valident pas la qualité linguistique globale.
- Relecture GitHub exacte des 17 fichiers de code, tests et configuration à a6cb1106. Aucun marqueur de conflit ni déséquilibre textuel des accolades et directives conditionnelles. Aucune compilation ou validation d’exécution Swift.

## 31 décembre 2026 — matrice cumulative après d324c8c7

Cette matrice actualise les statuts du tableau initial. Les scénarios détaillés, les exigences transversales et les réserves précédentes restent applicables. [Diff du code](https://github.com/Vekaid-T-Engine/vekaid-app/compare/d324c8c75ac88a73d5b46c46c423ce9002fb0f66...3993d87371240db99bf9539c96cb7597a785d70c). La colonne technique indique la portée de la preuve. Une relecture seule laisse la validation technique ouverte. Aucun résultat de recette IPA 70 ne valide un nouveau parcours de la 71.

|IPA70|Implémenté, périmètre et preuve|Validé techniquement|Validé fonctionnellement|En attente de recette physique|Bloqué ou restant|
|---|---|---|---|---|---|
|01|Fonds et composants 4b65ee96, 82f55597 · Fond commun de connexion et courriel 1c8a4982|Revue seule|Non|Comparer les onglets, contraste et mouvement réduit · Comparer graphite et reflets avec Home, contraste renforcé et transparence réduite|Photos et harmonisation|
|02|Langue et protections des liens ab6ef7e6, c4aef685 · Conseil après vérification ou réinitialisation 2487bc21|Revue seule|Non|Recevoir, vérifier, expirer et renvoyer · Contrôler le dernier lien reçu, l’expiration et le dossier indésirable|Accès Firebase MFA, modèles, DNS et délivrabilité|
|03|Ressource Google 7e6bec59 · Indications VoiceOver des fournisseurs indisponibles 1c8a4982|Revue seule|Non|Connexion et retour des deux fournisseurs · Vérifier Apple et Google avec et sans fournisseur actif|Capacités Apple à confirmer|
|04|Seuil conservé, gestion de session · Progression du mot de passe à la création 2487bc21|Revue seule|Non|Saisie, remplissage, récupération · Comparer clavier et bouton à 14 et 15 caractères, connecter un ancien compte|Ergonomie et parcours réel|
|05|Ordre Home 9cf48885 et missions f697393b · Reprise du premier exercice sans réponse pour le métier actif 141de316, e2c3c752|Revue seule|Non|Comparer six profils et deux durées, reprendre une mission · Changer de métier et vérifier que la reprise ne mélange pas les réponses|Mesurer la différenciation|
|06|Position du cadre, historique et taille exportée 7b6e3be7 · Réinitialisation par réglage et conservation après import invalide 8887fb44, 3f9f3593|60 cas géométriques Python|Non|Recadrer, pivoter, annuler, rétablir, rouvrir le fichier · Annuler une remise à zéro, importer un fichier illisible et comparer le résultat|Rendu et VoiceOver|
|07|Brouillon concurrent 75382d91, copie indépendante fbcf1f61 · Durées cibles réversibles sur un nouveau plan 9a23ef26|Revue seule|Non|Modifier deux versions, conserver les deux puis rouvrir · Répartir 30 secondes sur 7 plans, annuler, vérifier un plan par seconde minimum|Vérifier limite et conflit de fichier|
|08|Import vidéo et explications 68c8f3be · Photos et Fichiers dans l’éditeur de clips 112d22a5, ab0cebbc, d3991ee6|Revue seule|Non|Sélectionner un film local puis iCloud, annuler et réessayer · Annuler un transfert iCloud et charger un média sans vidéo en conservant la coupe précédente|Formats et autorisations|
|09|Introduction et navigation directe f697393b · Arrêt de l’introduction sur lien reconnu e2c3c752|Revue seule|Non|Démarrage à froid, widget, arrière-plan et mouvement réduit · Ouvrir le widget pendant l’animation et au retour au premier plan|Distinguer retour et nouveau processus|
|10|Comparaison avant écriture Home, entretien et storyboard f697393b, 286fc243, 75382d91 · Brouillons texte 3f9f3593, révisions 71728a17 et progression 99c48150|Revue seule|Non|Fermer, rouvrir, changer de compte, simuler un brouillon obsolète · Confronter deux éditions, vérifier le refus de perte et la possibilité de reprendre|Durabilité et isolation à confirmer|
|11|Chronologie aa0c7a4b, 5ee908c8 et relecture MP4 68c8f3be · Alerte avant troncature de voix 3537a864|Revue seule|Non|Couper, narrer, exporter et relire MP4 et SRT hors application · Comparer aperçu et export, refuser la coupe puis prolonger la vidéo et vérifier la fin du SRT|Contrôler la synchronisation et la piste sonore|
|12|Conservation de la proposition, voir historique · Expression demandée, alertes de format et répétitions 8887fb44|Revue seule|Non|Annuler une nouvelle demande et réutiliser la précédente · Tester modèle disponible ou absent, phrase manquante, contenu hors sujet et conservation du texte|Pertinence par métier et hors sujet|
|13|Libellés de veille 8ba3df51, 3993d873 · Quatre nouveaux groupes de textes dans 16 langues|80 entrées non vides, 16 langues et 64 nouvelles entrées relues|Non|Texte long, RTL et VoiceOver · Vérifier l’annonce vocale et les libellés longs, notamment en arabe|Couverture générale et qualité linguistique|
|14|Veille cceacf32, 8ba3df51, 3993d873 · Filtre par domaine et mention des illustrations 91dc9560, 034d3264|JSON publié et modèle Python ci-dessous|Publication seule|Ouvrir Sécurité, alterner, filtrer, lire et revenir · Changer d’archive, réinitialiser le domaine et combiner recherche et lecture|Diversité, images et écran noir à vérifier|
|15|Association et reprise Connect 9787f5c8, 87ce2994, a6cb1106 · Compte à rebours et annulation du remplacement PC 5819f3ff, 6131519b|Revue et preuves antérieures limitées|Non|Installer, associer, redémarrer puis remplacer le PC · Couper le réseau, reprendre, annuler un QR en cours puis vérifier le PC initial|Distribution Windows non signée|
|16|Rapport de livraison 7a4f062e, c06e3cb0 · Dernier bilan par étape et protection du journal 71728a17|Revue et libellés historiques|Non|Traiter une anomalie, changer de version et partager · Comparer une anomalie corrigée avec le dossier complet et inspecter le partage|Confirmer absence de données privées dans le rapport|
|17|Widget, activité et Academy 47c974df, 927080c7, 0f50878e, f697393b · Synchronisation des vues et solution de repli 99c48150, 4f23f51b, e2c3c752|505 identifiants FR/EN, preuve antérieure|Non|Ouvrir la question exacte à froid et à chaud, vérifier la progression · Répondre depuis le widget pendant une leçon, puis revenir sans écraser la progression|Extension et activité sur appareil|
|18|Note vers mission 326a9002, actualisation Home f697393b · Capture du plan d’entretien ae58d08a|Revue seule|Non|Créer depuis une note, retrouver dans Home, rouvrir sans doublon · Garder deux fois le même plan, filtrer Entretiens et ouvrir la mission depuis la note|Continuité entre comptes et modules|
|19|Bilan 5ca13255, navigation et plan partageable 286fc243 · Reprise et plan par profil ae58d08a, 141de316|Revue seule|Non|Réviser une réponse et inspecter le partage sans réponses privées · Vérifier le bilan à 7/7, modifier un critère et contrôler les données privées|Pertinence du bilan et persistance|

### Portée des nouvelles preuves

- GitHub à 3993d873, neuf commits de code sur sept fichiers Swift depuis d324c8c7. Contenus relus à l’identique, accolades et directives conditionnelles équilibrées textuellement, aucun marqueur de conflit. DeepSeek toujours à 0b2350bef11bfea08c76e2fc99bfdd0466977215. Aucun apport ultérieur à intégrer. Le rapprochement et les sept preuves historiques restent limités aux versions indiquées plus haut.
- Windows, calcul Python de la position du cadre pour trois tailles, quatre rapports et cinq positions avant arrondi des pixels. Aucun rendu Core Image. L’export vidéo contrôle dans le code la taille, la durée finie positive, la vidéo et l’audio attendu. Avertissement si écart supérieur à 0,25 s. Aucun MP4 généré ici.
- Correction du décompte Dot pour le [flux publié](https://github.com/Vekaid-T-Engine/vekaid-app/blob/d1b3650fa6df3267dcce072f04d375a3f59a1d6b/daily-briefing.json) du [run 52879764572](https://github.com/Vekaid-T-Engine/vekaid-app/actions/runs/52879764572). Sur 15 URL distinctes, 9 nouveautés dont 0 de Dot et 6 reprises attribuées à Dot. Douze liens sur github.com et trois autres domaines. Le nombre de domaines ne mesure ni les éditeurs indépendants ni la diversité des sujets.
- Python Windows, simulation sur les 32 768 sous-ensembles des 15 positions publiées. Conservation des indices, premier tour avec un article par domaine présent et ordre interne stable. Le tri est facultatif. Aucun changement de collecte, de sélection Dot ou de publication.
- Aucun ancien test, aucune compilation Swift ou Xcode, aucune exécution iOS. Livraison 71 non validée. Les critères de sécurité, gratuité, accessibilité, références visuelles, Academy, voix et interconnexion restent ouverts jusqu’à preuve adaptée.

### 31 décembre 2026 — suite de 5c3d68b0

[Comparaison des vingt commits de code](https://github.com/Vekaid-T-Engine/vekaid-app/compare/5c3d68b0f6ae0b9bf8298e6077c61b889fe65fa8...d3991ee6932719b0b694cc8b5de70dde16aaa8ea). Chaque ligne ci-dessus conserve les preuves précédentes. Les ajouts de cette passe relèvent uniquement de l’implémentation et de la revue GitHub. Les validations techniques antérieures ne sont pas étendues aux changements. Aucun retour physique clôturé.

- Relecture des onze fichiers Swift à 112d22a5, puis des trois fichiers ayant évolué jusqu’à d3991ee6. Contenu distant identique au texte soumis, accolades et directives conditionnelles équilibrées textuellement, aucun marqueur de conflit. Quatre dictionnaires de seize valeurs non vides (courriels, réessai Connect, reprise d’entretien et illustration). Ces vérifications ne détectent pas toutes les erreurs Swift.
- Le PC Windows est devenu indisponible. Aucun contrôle Python Windows ni Swift ajouté à cette passe. Aucun XCTest, simulateur, build Xcode ou IPA. Aucune modification du flux, du moteur éditorial, des agents ni des automatisations.
- Vérification prioritaire à la prochaine recette autorisée. Ouvrir une question depuis un widget pendant une mission en cours de saisie, terminer la saisie et vérifier la progression dans Academy. Depuis Home, reprendre un entretien partiel, enregistrer le plan dans Second Brain et créer une mission. Changer de compte et vérifier l’isolation. Dans Studio, importer deux clips, annuler un troisième import et comparer les durées des pistes et du SRT après partage.
- Limites maintenues. Les contrôles de texte locaux ne jugent pas la pertinence du scénario. Une piste audio présente ne prouve pas l’intelligibilité de la voix. Le bilan Release reste déclaratif. La distribution Windows signée et les courriels de production restent externes à ces changements. La sélection des domaines ne diversifie pas la collecte.

## 2027-01-02 · P0 · IPA70-01 · Régression physique IPA 71

Sur iPhone, le fond paraît presque immobile. Le commit 4b65ee966503a9a104598bd87d09b6d66a262cb6 a remplacé les 13 rubans et le halo mobile par un satin fixe, supprimé la déformation et réduit la cadence cible de 60 à 30 Hz. Le commit 1c8a4982 a étendu ce fond partagé à la connexion et au courriel. Le dock reste indépendant.
Correction 228264c6799d53735ae36710295a146a78c14a50 sur la candidate 72. VEKAIDDesign.swift identique à l’IPA 70 (6d37cb33234286d305a512f92831a992c221c6c6), blob Git 77218215406b285de61f33b64e7ab288b3132311. Le routage commun de la connexion est conservé. Aucun changement de session ou de dock.
Implémenté et vérifié par comparaison de sources. Recette physique restante sur les cinq onglets, la connexion et le retour au premier plan, fluidité et reflets en mode sombre, mouvement réduit système et application, contraste renforcé et transparence réduite. Ne pas supprimer ni modifier substantiellement un visuel validé sans autorisation explicite, sauf impératif technique documenté.
