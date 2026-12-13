# VEKAID Native · Graphite × Liquid Silver × Subtle Titanium Blue

Direction validée par le propriétaire le 13 décembre 2026. C'est une évolution de l'identité historique (graphite, argent, V officiel, orbite), pas son remplacement. Le bleu titane appartient à VEKAID : il n'est pas imposé aux autres produits.

## 1. Règle

- L'interface est neutre pour l'essentiel. La couleur est ressentie avant d'être remarquée.
- Le bleu titane marque **ce qui se touche, ce qui est choisi et ce qui progresse**, et rien d'autre (HIG *Color* : ne pas donner à du texte non interactif la couleur qui signale l'interactivité).
- Répartition indicative : 85 % de surfaces neutres, 10 % d'argent et de blanc, 5 % au plus de bleu titane. Le contraste et l'accessibilité passent avant ce ratio.
- Les couleurs sémantiques du système (succès, avertissement, erreur) ne sont pas remplacées.

## 2. Tokens

Les valeurs ne sont écrites que dans `Sources/VEKAIDNative/VEKAIDDesign.swift`. `VEKAIDColorTokenTests` refuse toute valeur RVB ou hexadécimale ailleurs.

| Rôle (`VEKAIDTheme.`) | Valeur | Usage |
|---|---|---|
| `backdrop` | graphite `#0B0D10` | fond |
| `surface`, `interactiveSurface` | `#12161B` | panneaux discrets, cartes touchables |
| `surfaceRaised` | `#1A1F26` (dérivé) | carte principale, bouton secondaire |
| `ink`, `paper` | blanc doux `#F3F5F7` | texte, bouton principal |
| `muted` | `#C5CCD5` (argent éclairci) | texte secondaire, ≥ 10:1 sur graphite |
| `metallicHighlight` | argent `#AEB7C2` | reflets, sur-titres |
| `accent`, `tint`, `progress` | titane `#7298C9` | contrôles, liens, barres de progression ; 5,6 à 6,5:1 |
| `accentSecondary`, `selected`, `accessibleAccent` | titane lumineux `#B7D2F2` | marque de sélection, arc de l'orbite ; ≥ 10:1 |
| `selectedFill`, `pressed` | titane profond `#405D82` | segment choisi sous texte clair (6,2:1), contour pressé |
| `selectedSurface` | `#DCE6F2` (dérivé) | capsule active du dock |
| `focus` | interactif `#4E7BFF` | réservé aux états qui exigent un signal plus fort |
| `glassTint` | titane à 10 % | teinte du Liquid Glass du dock |
| `liquidSilver` | blanc doux → argent → titane lumineux | contour de l'offre choisie |

Le V officiel garde son dégradé argent historique (`VEKAIDMark.silver`), sans modification.

## 3. Application

| Écran | Accent appliqué | Ce qui reste neutre |
|---|---|---|
| Lancement | aucun | V, anneaux, halo, vague de points |
| Onboarding | indicateur de page ; reflet titane de l'arc de l'orbite | V argenté, sur-titre argent, cartes |
| Connexion | interrupteur « rattacher les données » | boutons officiels Apple et Google, états indisponibles |
| Accueil | arc de l'orbite du héros, barre de progression d'Aujourd'hui | cartes, titres |
| Dock | capsule active blanc doux touché de titane, Liquid Glass teinté à 10 % | cinq icônes, geste continu, déformation, retour haptique |
| Academy | barre de progression, contrôles | cartes de cours, textes longs |
| Travail | filtre de missions choisi (titane profond) | statuts, formulaires |
| Release, Code, Live | barres de progression | contenu |
| Premium | offre choisie (contour argent → titane, pastille d'économie), coche de l'offre gratuite | prix StoreKit, conditions, mention de test |
| Global | teinte des contrôles (`tint`), contour pressé des boutons | surfaces en graphite légèrement bleuté |
| Atmosphère | reflet titane statique et faible dans un coin | photo, voile |

Avec Augmenter le contraste ou Réduire la transparence :

- les remplissages redeviennent opaques et neutres ;
- la capsule du dock redevient blanche ;
- l'arc de l'orbite redevient blanc ;
- le filtre choisi redevient gris.

Aucun nouvel effet animé permanent n'est ajouté.

## 4. ProofGate (lot a792ed7)

**Verdicts tant que la CI macOS et la recette visuelle de Kevin n'ont pas eu lieu.**

| Contrôle | Verdict | Preuve |
|---|---|---|
| Identité historique préservée | PASS (code) | V, `VEKAIDMark.silver`, orbite, lancement non modifiés ; diff a792ed7 |
| Accent bleu subtil | UNVERIFIED | captures après en attente |
| Cohérence graphique | UNVERIFIED | captures après en attente |
| Lisibilité et contraste | PASS (calcul) | `VEKAIDColorTokenTests` : ratios WCAG de chaque rôle sur chaque surface |
| VoiceOver | PASS (code) | aucun libellé ni trait modifié ; parcours UI en attente |
| Dynamic Type | PASS (code) | aucune taille changée |
| Réduire les animations | PASS (code) | aucun effet animé ajouté |
| Réduire la transparence / Augmenter le contraste | PASS (code) | remplissages neutres et opaques conservés |
| iOS 16 et suivants | UNVERIFIED | `glassEffect(.tint)` limité à iOS 26 derrière `#available` ; CI en attente |
| 16 langues | PASS (code) | aucun texte modifié |
| RTL | UNVERIFIED | parcours arabes en attente |
| Performances | PASS (code) | dégradés statiques, aucun nouveau `TimelineView` |
| Non-régression fonctionnelle | UNVERIFIED | CI en attente |
| Gestes du dock | UNVERIFIED | `NativeDockDragJourneyTests` en attente ; seule la couleur de la capsule change |
| Authentification et StoreKit 2 | UNVERIFIED | tests en attente ; délai de 10 s ajouté au chargement des offres |
| Validation artistique | UNVERIFIED | recette visuelle de Kevin |
