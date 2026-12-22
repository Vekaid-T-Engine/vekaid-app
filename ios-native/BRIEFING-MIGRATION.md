# VEKAID Native — Veille mondiale, lecture seule

## Sources et preuves

- Point de départ : `main` `4ed08898fbc87f2257c5e3621ca41d09aff8dbe5`. Transposition de `briefing-refresh.js`, `v23-core.js`, `security-center.js` et du contrat publié dans `docs/BRIEFING-ON-DEMAND.md`.
- Copie embarquée : fichier brut Git `briefing-live` au commit `34dbf3df5d127a3861f9745e7be3733a19fecd0f`, 232 078 octets, SHA-256 `8cd68d967c9d8943917262164b24dff77ac659ede755f33f1651fcbb175e5c46`. L'API brute publique interrogée le 3 décembre a livré les mêmes octets. L'édition indique le 2 décembre à 03:14:13,703 UTC, 5 articles.
- La publication Pages a répondu HTTP 200 au chemin exact, 98 149 octets, SHA-256 `519237973fdf9a813c7c9a38665b34117f184661018da7ebe9eb69a30ad6bca4`, identique au `daily-briefing.json` de la base Git ; elle est antérieure à l’édition de la branche.
- Les articles sont affichés comme texte ; titres, sections, dates et sources proviennent de ces publications. Les traductions publiées sont utilisées si complètes, sinon une carte entière reprend le français d’origine. Les libellés existants sélectionnés proviennent des dictionnaires Web ; nouveaux messages d’erreur natifs restent en français. Aucune actualité, action distante, authentification ou donnée de diagnostic n’est simulée.

## Comportement

- Ouvrir `NativeBriefingView()` dans une pile de navigation SwiftUI. Conserve le module `NativeLiveView` distinct. La vue ne déclenche jamais une recherche GitHub ni une issue : relecture des deux publications uniquement à l’ouverture et sur action explicite. Aucun polling ni contrat de service externe.
- Deux GET parallèles en session éphémère, sans compte/jeton/cookie, sans cache URLSession. Chemins HTTPS et origines effectives exacts, redirections refusées, délais bornés, réponse plafonnée à 1 Mio avant décodage. La limite est appliquée aussi après décompression et indépendamment des en-têtes.
- Validation de l’édition (schéma, volume, champs, vraie date, limite d’avance de 5 min, liens HTTPS) ; contraintes supplémentaires sur la branche publiée (maximum cinq articles, les six sections, identifiants et unicité). Pas de chargement automatique des sources tierces. L’ouverture d’un lien est une action explicite iOS.
- Priorité à l’édition la plus récente après validation, sans recul lors d’une panne, réponse invalide, limite GitHub ou publication plus ancienne. À égalité Pages/branche, la branche prime comme sur le Web ; une édition déjà conservée pour la même branche/même date n’est pas écrasée par une réponse différente. Date/branche/origine locale ou réseau et statut restent visibles.
- La fraîcheur exige le même jour calendaire Europe/Paris et un âge <= 24 h. Les éditions locales et intégrées ne sont pas présentées comme si elles venaient d'être publiées. Un cache indisponible ne rend pas les articles invisibles. Aucune donnée privée dans le cache d’éditions publiques, remplacement atomique de la dernière édition validée, copie embarquée toujours disponible.

## Vérification

XCTest Foundation isolé sous Swift/Linux : dates de fraîcheur, bornes et URLs, dernier résultat après relance, comportement quota/HTTP, injection d'une panne du cache, provenance/16 langues de l’édition réelle et deux GET réels optionnels via `VEKAID_TEST_PUBLIC_BRIEFING=1`. Parse SwiftUI sans SDK Apple. Restent à tester sur simulateur / appareil : accès LTE, mode avion, VoiceOver, RTL, tailles de texte et contraste.
