# Academy Native — premier lot de migration

Source de référence : `4ed08898fbc87f2257c5e3621ca41d09aff8dbe5` (VEKAID Web, issue #164).
Aucun fichier Web ni CI n'est modifié. Aucun parcours n'a besoin du réseau pour être lu.

| Parcours Web | Réalisation iOS | Preuve / état |
| --- | --- | --- |
| Bibliothèque de 49 fiches | 49 identifiants historiques, texte explicatif, exercice à 2 réponses, correction, mise en pratique, source HTTPS | Packs repris par extraction déterministe ; 6 tests portables. Recette iOS à faire. |
| Révision quotidienne | Nombre à revoir / étudiées, ouverture de la prochaine fiche, ordre des réponses variable, cadence 1/3/7/14/30 jours, remise à zéro après erreur | Store versionné local, atomique et protégé sur iOS. Cadence et reprise testées avec XCTest Foundation/Linux. |
| Parcours métiers | 5 parcours, liens vers la recherche locale de fiches, mêmes intentions pédagogiques | Contrôle d'intégrité des ressources ; parcours UI à vérifier. |
| Certification Center | 38 ressources officielles, catégories, recherche, priorité, filtres, partage, progrès déclaratif | Les données ne sont pas un contrôle en temps réel des prix/conditions ; date source conservée. |
| Langues | Sélecteur de 16 langues, français original, anglais/chinois écrits dans le dépôt, 13 autres packs générés en amont ; direction arabe RTL | Tous les identifiants et les URLs sont contrôlés, pas la qualité de chaque traduction. Les clés d'interface reprises à l'identique sont signalées dans l'index. |
| État Web privé | Import natif explicite des révisions absentes via la sauvegarde v23 (Web 23.50.1, schéma 2) | Aperçu et confirmation. Pas de lecture du stockage Safari ; aucun état Web effacé ni état natif remplacé. |

## Périmètre et contrôles

- Pas de mot de passe, synchronisation ou action distante. Une référence documentaire est ouverte uniquement par action explicite ; les liens sont issus du catalogue et validés HTTPS sans identifiants.
- La progression de l'Académie (fiches/états déclaratifs uniquement) est séparée dans Application Support. Un état illisible ou version inconnue bloque les écritures, au lieu de recommencer à zéro. Cette progression appartient pour l'instant à l'installation locale, pas à une identité multi-compte.
- La recherche ne transmet rien. La saisie normalise casse, accents, largeur ; les chapitres/titres FR restent indexés pour que les raccourcis métiers sourcés fonctionnent.
- Les fichiers `Academy-*.json` sont des dérivés versionnés de sources Git. L'index fixe le commit, les SHA-256 et la provenance des corpus. Aucune exécution JavaScript pendant l'extraction.
- Workflow V7 §73/§128 : données Web inchangées, import additif/confirmé, aucun remplacement implicite ; §74/§127 : contrôles iOS à compléter (VoiceOver, 320/390/430 pt, Dynamic Type, langues et RTL). L'interface n'ajoute pas d'animation obligatoire, utilise les tailles de texte système et un état de progression non décoratif.
- Ne pas confondre intégrité des fichiers, compilation SwiftUI, rendu visuel et recette iOS. Swift 6.4.3 a compilé le module Foundation isolé et exécuté quatre tests XCTest sur Linux ; l’analyse syntaxique de la vue SwiftUI passe également. Aucun résultat de simulateur ou d’appareil physique n’est revendiqué à partir de ces tests.

## Reproduire / actualiser

```sh
python3 ios-native/generate-academy.py --check
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s ios-native/tests -v
```

Actualiser uniquement avec un SHA Web relu explicitement (`--source-ref SHA`), vérifier le diff de contenu et réviser la promesse de couverture. Les tests qui fixent le SHA et les quantités sont à adapter si la référence change. Les liens externes ne sont ni visités ni confirmés par le test du corpus.

## Import additionnel des révisions Web

Sur VEKAID Web 23.50.1 : exporter la sauvegarde JSON depuis les réglages. Puis, dans Academy > Sauvegarde Web v23, sélectionner le fichier dans l’iPhone. La feuille d’aperçu indique les fiches ajoutées et les révisions existantes conservées ; aucune écriture avant confirmation. Réimporter le même fichier n’écrit rien. Si l’état natif a évolué après l’aperçu, une nouvelle sélection est requise.

Le codec suit le producteur `backup()` et la sauvegarde de révision `academyLesson()` de `v23-core.js` dans le commit référent. Il contrôle l’identifiant/version d’enveloppe, les 49 identifiants du catalogue épinglé, le miroir exact `academy`/sous-ensemble `meta`, l’unicité et les champs UTC/epoch de la cadence. Fichier régulier ≤ 5 Mo ; 20 000 entrées meta au plus, aucune donnée hors Academy conservée. L’export n’a pas de signature et ne prouve pas une identité utilisateur. Les certifications restent inchangées : la PWA les conserve dans une clé locale hors de ce fichier.

SwiftUI analysé syntaxiquement ; quatre tests Foundation/Linux couvrent les ajouts sans remplacement, le réimport sans changement, le miroir incohérent et les champs invalides, la monotonie de validation à la confirmation et la conservation du fichier source. Le sélecteur Fichiers et l’expérience iOS restent à vérifier.
