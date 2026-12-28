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

## 2 bis. Hiérarchie des surfaces en mode sombre (13 décembre 2026)

Plus une surface est haute, plus elle est claire. La profondeur se lit sans bordure marquée ni ombre lourde. Les quatre niveaux sont définis dans `VEKAIDTheme.Elevation` et nulle part ailleurs.

| Niveau | Valeur | Surfaces |
|---|---|---|
| `background` | `#0B0D10` | fond des écrans (atmosphère) |
| `secondary` | `#12161B` | cartes secondaires, lignes de liste, panneaux discrets, piste des filtres |
| `primary` | `#1A1F26` | carte principale d'un écran, cartes d'offres Premium, en-tête Academy, boutons secondaires |
| `floating` | `#252C35` | feuille de connexion, recherche globale, dock (repli opaque et voile sous iOS 16 à 25) |

Règles :

- **Contours :** les traits fins passent de 18 % à 10 % (cartes principales) et de 9 % à 6 % (cartes secondaires). Ils restent forts avec Augmenter le contraste.
- **Liquid Glass :** le verre du dock sous iOS 26 est conservé. La recherche globale garde le matériau système, voilé du niveau flottant, ou opaque avec Réduire la transparence.
- **Composants système :** fenêtres de confirmation (`confirmationDialog`, `alert`) et menus contextuels gardent les matériaux système (HIG). Ils ne sont pas recolorés : N/A.
- **Tests (`VEKAIDColorTokenTests`) :**
  - valeurs exactes des quatre niveaux ;
  - luminance strictement croissante, avec un écart de contraste d'au moins 1,05 entre deux niveaux voisins ;
  - texte (≥ 7:1), texte secondaire (≥ 7:1), titane (≥ 4,5:1) et titane lumineux (≥ 7:1) lisibles à chaque niveau.
- **Contraste mesuré sur le niveau flottant :** texte 12,9:1, texte secondaire 8,7:1, titane 4,73:1.

**Proof (719b18a, run 49174777027, iOS 18):**

- 268 package tests and 50 + 15 UI journeys passed.
- `evidence/elevation/before-after-ios18.jpg` compares 4f4fa9e and 719b18a on the same screens: the sign-in sheet and global search move to the floating level, the cards to their level, and the yearly saving stays on one line.
- The visible separation between levels is judged on these captures. No numeric threshold is asserted, because none is normative.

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

## 4. ProofGate

**Mesures sur 4f4fa9e** : run 49113894647.

- Job `build` : Xcode 16.4, simulateur iOS 18.
- Job `sdk26` : Xcode 26.3, simulateur iOS 26.

**Captures** :

- `evidence/titanium-blue/before-after-ios18.jpg` : six écrans, avant (f7e11a2) et après (4f4fa9e) ;
- `evidence/titanium-blue/commercial-ios26.jpg` : écrans commerciaux sous iOS 26.

**Archive Appetize** : artefact `VEKAID-iOS26-Native-Simulator` du même run.

| Contrôle | Verdict | Preuve |
|---|---|---|
| Identité historique préservée | PASS | V, orbite, wordmark et lancement identiques sur les captures avant/après ; `VEKAIDMark.silver` non modifié |
| Accent bleu subtil | PASS (à confirmer par Kevin) | Bleu seulement sur les liens, interrupteurs actifs, sélecteurs, filtre choisi, indicateur de page et offre choisie ; surfaces et textes neutres |
| Cohérence graphique | PASS | Même rôle, même couleur sur tous les écrans capturés |
| Qualité commerciale | UNVERIFIED | Recette de Kevin. Défaut corrigé après les captures : pastille « Économie de 33 % » coupée sur deux lignes sous iOS 26 (corrigé dans le commit suivant, test ajouté) |
| Lisibilité et contraste | PASS | `VEKAIDColorTokenTests` (ratios WCAG) ; captures |
| VoiceOver | PASS | Parcours UI fondés sur les libellés d'accessibilité : 50/50 sous iOS 18 et iOS 26 |
| Dynamic Type | PASS | Capture `29-Accueil-Texte-Accessible` ; tailles inchangées |
| Réduire les animations | PASS | Parcours lancés avec Réduire les animations ; aucun effet animé ajouté |
| Réduire la transparence / Augmenter le contraste | PASS (code) | Repli neutre et opaque dans le code ; pas de capture dédiée |
| iOS 16 et suivants | PASS (compilation) | Cible iOS 16 compilée avec Xcode 16.4 et 26.3 ; teinte du verre seulement sous `#available(iOS 26)`. Aucun appareil iOS 16 testé |
| 16 langues | PASS | Captures `32-Accueil-*` dans les 16 langues ; `NativeCommerceTests` |
| Navigation RTL | PASS | `28-Accueil-Arabe`, `45-Connexion-Arabe`, `NativeDockDragJourneyTests` (ordre RTL) |
| Performances | PASS (code) | Dégradés statiques, aucun nouveau `TimelineView` ; pas de mesure Instruments |
| Non-régression fonctionnelle | PASS | 266 tests du paquet et 50 parcours UI sous iOS 18 et sous iOS 26 |
| Gestes du dock | PASS | `NativeDockDragJourneyTests` (relâchement sous le doigt, RTL) sous iOS 18 et iOS 26 |
| Authentification et StoreKit 2 | PASS | `NativeCommerceTests`, achat `NativeSubscriptionStoreKitTests`, `NativeCommercialExperienceJourneyTests` sous les deux systèmes |
| Validation artistique | UNVERIFIED | Recette visuelle de Kevin |

**Échecs CI restants, hors code produit** (zone build ChatGPT) :

- l'enregistrement vidéo du simulateur dépasse 12 s, déjà le cas sur la base #176 ;
- le job `sdk26` atteint sa limite de 120 min pendant la dernière étape, la build appareil non signée.
