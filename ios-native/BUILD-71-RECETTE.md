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
