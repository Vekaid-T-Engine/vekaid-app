# Recette ciblée des 12 échecs UI du 27 décembre 2026

Référence de diagnostic : run 52034616574, job 160888935337, révision 6275f2b826b989e99a08a28d24821ff0c595bd9c. Bilan observé : 65 tests, 12 échecs, 1 ignoré ; SDK26 annulé. Le build 54 (680cff421ca05c610c25e0124551801fec1b921f, artefact 17948059050) est conservé. Les corrections suivantes sont des hypothèses fondées sur les lignes et les parcours du journal, pas des résultats XCTest.

1. Accueil premium : le carrousel est facultatif depuis la priorité propriétaire. Le test ouvre véritablement le volet avant de vérifier les valeurs puis le referme, sans déplacer ni supprimer les accès compte et invité.
2. Dock : après le glisser, contrôler le vrai écran Accueil et atteindre le résumé déplacé dans la refonte.
3. Guide vers Code : router après la fermeture de la feuille, présenter les explications ligne par ligne en premier et proposer un défilement vers le résultat. Vérifier la première explication réelle, sans exécuter le code.
4. Veille anglaise : atteindre la carte, attendre le vrai bouton de lecture distante avec un identifiant stable et vérifier son libellé anglais ; retirer l'ancien succès alternatif fondé sur la simple présence d'une barre de navigation.
5. Mission : afficher l'annulation après la ligne concernée quand elle reste visible, sinon au-dessus de la liste filtrée. Préserver l'identité de la ligne et revalider la seconde action et la persistance.
6. Second Brain : résoudre l'ambiguïté des éléments portant le titre de la note par la sélection d'un résultat explicite, en exigeant son affichage réellement accessible.
7. Accueil et filtres : faire défiler vers les deux compteurs réels et vérifier toujours la sélection des filtres.
8. Mesures : réutiliser le UISwitch accessible déjà utilisé dans Profil, vérifier la valeur effectivement persistée et maintenir le consentement désactivé par défaut.
9. Live : placer le champ d'invitation sécurisé avant les options de scan ; vérifier son accès et l'interdiction d'association sans invitation.
10. Rappels et retour : vérifier le retour explicite au Profil ou la resélection documentée du dock, puis accéder à l'aide et au formulaire sans envoi.
11. Guide Profil : identifier son titre et vérifier la fermeture réelle, sans réinitialiser l'onboarding.
12. Studio/checklist : amener la vraie commande à l'écran avant de vérifier son accessibilité.

Le helper de défilement parcourt les deux directions pour les lignes virtualisées ; les assertions de comportement, les contrôles de confidentialité et l'architecture native restent en place. Aucun écran de la refonte n'est supprimé. La validation requiert un nouveau run ciblé sur ces douze identifiants, et non une relance des anciens runs. Les suites intégrées de compilation et contrôles obligatoires du workflow existant peuvent s'exécuter sur le nouveau SHA ; aucune protection ne doit être contournée. Aucun XCTest n'a été exécuté dans cette session d'édition ; la compilation et les assertions doivent être confirmées sur GitHub puis, séparément, sur iPhone. La publication de la veille attend toujours l'artefact du run normal sur main issu de #189 et le Harness indépendant ; le cache conservé n'est pas une nouvelle édition. Budget supplémentaire engagé lors de la préparation : 0 €.
