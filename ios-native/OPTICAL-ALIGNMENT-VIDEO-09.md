# Vidéo 09 — Alignement optique (26 décembre 2026)

Référence @GUHMP4, « HOW did I not know about optical alignment before I built my app?? », 73,6 s. Analyse des images et sous-titres visibles, sans transcription audio. 6–20 s : comparaison entre centre géométrique et poids visuel; 26 s : correction typique proposée de 3–6 %; 53 s : exemple CSS translateX(1px). Ce pourcentage est une heuristique, pas une norme.
Sources : [Apple HIG Icons](https://developer.apple.com/design/human-interface-guidelines/icons), [SF Symbols](https://developer.apple.com/design/human-interface-guidelines/sf-symbols/).

## Adaptation cumulative
Base exacte vidéo 08 : 2754027285b281d07d9209b6287346bcdf8068c2, branche work/video-batch-20261226. Les symboles système (dont le dock iOS 26) bénéficient de leur alignement natif; ne pas les décaler globalement. Les icônes historiques du dock de repli sont des tracés originaux sur 24 points. Estimation indépendante du centre de masse linéaire de leurs contours (pondération par longueur, sans simuler les recouvrements/épaisseur) : maison y≈14,23, chapeau Academy y≈10,35, centre de grille y=12. Correction candidate partielle et conservatrice : maison remontée de 1,25 pt, Academy descendue de 1,25 pt à taille 24 pt (5,21 %), proportionnelle à la taille. Autres symboles inchangés. Translation uniquement du dessin dans son cadre, ni des tracés sources, ni des boutons, zones tactiles, textes, ordre RTL, gestes, identifiants, accessibilité, animations ou couleurs. Le déplacement vertical est identique en RTL.
 
## Validation
- SHA des deux blobs sources vérifiés contre l'arbre Git de la vidéo 08. XCTest ajouté pour limite 6 %, mise à l'échelle et containment du tracé avec épaisseur approximée à plusieurs tailles. Aucune exécution XCTest ou compilation Xcode déclarée.
- Recette finale : comparer dock de repli iOS 18 avant/après, toutes les icônes au repos et sélectionnées, et à grande taille de texte, RTL, contraste élevé, VoiceOver et geste de glissement. iOS 26 : vérifier visuellement que le dock système n'est pas touché. Corriger ou annuler les nudges si la mesure visuelle ne confirme pas le bénéfice.
- Règle universelle : privilégier les alignements natifs, évaluer le poids visuel des dessins personnalisés dans leur contexte; ajuster seulement leur rendu, en conservant géométrie des zones tactiles et accessibilité. Ni 1 px ni 3–6 % systématiques.
Pas de nouvelle dépendance, fusion ni IPA intermédiaire demandé.
