# Vidéo 08 — Dark mode et couleurs sémantiques (26 décembre 2026)

Référence @GUHMP4, 65,87 s. Analyse des images et sous-titres visibles (pas de transcription audio). À 22–28 s comparaison clair/sombre; à 33 s le mode sombre est présenté comme un attendu; à 44–50 s le code React Native centralise la sélection de palette avec useColorScheme. Ce hook n'est pas à installer dans l'app SwiftUI.

Sources : [Apple HIG Dark Mode](https://developer.apple.com/design/human-interface-guidelines/dark-mode), [React Native useColorScheme](https://reactnative.dev/docs/usecolorscheme).
Le confort dépend du contexte d'éclairage et des préférences; aucune promesse médicale ou d'autonomie spécifique.

## Adaptation cumulative
Base vidéo 07 : ac87dd70541a698a3b1655292ca57fc5cce6ba5f, branche work/video-batch-20261226. Le système de thèmes et le graphite existaient déjà. Renforcement, pas une refonte : palette claire Academy nommée et réutilisée par les rôles dynamiques, niveaux de surface adaptatifs, fond d'action cohérent en contexte clair, contour secondaire utilisant l'encre du contexte, fond blanc des réponses centralisé. Les valeurs de Direction A, la lecture papier Academy, les formes concentriques vidéo 07, l'identité, les gestes et la persistance restent intacts. Le shell garde son graphite imposé : une apparence globale claire ou automatique doit être validée par le propriétaire et auditée sur tous les écrans avant de retirer ce choix. Ne pas présenter cette étape comme un mode système complet.

## Validation
- SHA des trois blobs sources comparés à l'arbre Git de la vidéo 07.
- Calcul indépendant des 20 couples de contraste texte/états sur les quatre fonds papier : encre >= 13,17:1, texte secondaire >= 5,75:1, accent >= 8,07:1, états correct/incorrect >= 5,42:1. Les assertions XCTest correspondantes sont ajoutées, non exécutées sur Xcode.
- Recette finale cumulative : Academy papier, réponse neutre/sélectionnée/correcte/incorrecte; action principale et secondaire, visibilité des contours et lecture; vérifier le graphite inchangé et les états Augmenter contraste/Réduire transparence, Dynamic Type et RTL; passer les tests de tokens et contrôler sur iOS 18/26. Pas de compilation IPA intermédiaire ni nouvelle dépendance.
- Réutilisation universelle : les composants partagent des rôles sémantiques plutôt que des couleurs par écran; tester les contrastes dans chaque apparence effectivement proposée, y compris les états interactifs. Ne pas activer un thème non validé uniquement en inversant les couleurs.
