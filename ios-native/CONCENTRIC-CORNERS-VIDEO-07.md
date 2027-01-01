# Vidéo 07 — Corner Concentricity (26 décembre 2026)

Référence : vidéo de @GUHMP4, « Why was I not using this Apple API sooner? », 55 s. Vers 10 s le schéma montre le centre commun ; vers 26 s la documentation de ConcentricRectangle ; vers 42 s l'exemple containerShape et padding. Analyse des images et sous-titres visibles, pas de transcription audio.

Sources officielles : [ConcentricRectangle](https://developer.apple.com/documentation/swiftui/concentricrectangle), [containerShape](https://developer.apple.com/documentation/swiftui/view/containershape(_:)), [HIG Layout](https://developer.apple.com/design/human-interface-guidelines/layout).

## Adaptation cumulative
Base exacte vidéo 06 : `4d578835ccbe836c54ae4a2b469b9fa336dd9ee1`, branche `work/video-batch-20261226`. Aucun retour sur main, aucune fusion, aucun IPA intermédiaire demandé.
- Conteneur de réponses Academy : groupe local de rayon 24 pt, retrait de 8 pt, teinte discrète issue de la palette de lecture; fond et contour des réponses utilisent la forme concentrique sur iOS 26. Les actions, l'ordre des réponses, les composants de feedback, les identifiants, les états sélectionnés et le minimum 52 pt sont conservés.
- Éditeur de missions : activation opt-in sur les panneaux contexte, résultat, vérification et preuve. Les champs seuls héritent du conteneur natif; titre autonome et boutons natifs inchangés.
- Compatibilité : garde compiler >= 6.2 et disponibilité iOS 26; fond et contour historiques en RoundedRectangle sur iOS antérieur, aucune dépendance. Préserver Liquid Glass, palette A, compagnon, notifications, métriques locales, navigation, logique métier et données.

## Recette à intégrer au lot final
1. Sur iOS 26, comparer une réponse Academy neutre, correcte et incorrecte et les champs de mission : courbes et contraste, aucun clipping de texte en Dynamic Type, RTL et zone tactile intacte.
2. Sur iOS 16–18, contrôler le rendu de repli des champs et réponses.
3. Réutiliser les scénarios existants de réponse, progression, création/annulation et persistance; vérifier la géométrie à partir de captures réelles de la révision finale. Ne pas confondre une revue statique avec une exécution XCTest ou une recette iPhone.
4. Aucun nouveau service, aucune dépense supplémentaire, aucune compilation IPA intermédiaire.

Contrôles effectués : SHA des quatre blobs sources avant édition vérifiés sur GitHub ; tous les identifiants d'accessibilité inchangés ; 12 marqueurs d'actions et de sauvegarde existants inchangés. Aucune compilation Swift/Xcode exécutée.
