# Implementation handoff — 23 December 2026

Owner approved 45 static mockups. Native implementation candidate: shared editorial surfaces, dock, home, work, academy, intelligence, onboarding and selected secondary views. Not a pixel-perfect implementation of all 45 screens; remaining routes inherit semantic components. Build and visual review pending. No new dependencies or payment.

# VEKAID — Direction artistique proposée · 23 décembre 2026

**Statut : maquettes avant validation.** 45 écrans statiques originaux, conçus à partir des fonctions identifiées dans les sources locales du produit et de la bibliothèque de références du Workflow universel. Aucun commit, déploiement, changement SwiftUI ni changement fonctionnel. Les valeurs de progression, titres des missions, cours et données d'exemple ne sont pas des données personnelles ou résultats de production. Les sources conservées localement ne prouvent pas que chaque parcours existe dans la version distante actuelle ; les actions seront rapprochées du dépôt et seules celles réellement disponibles seront implémentées. Les écrans internes restent réservés au build interne. Lancement gratuit, Premium désactivé.

## Identité
- Graphite #0B0D10, argent #AEB7C2, bleu titane #AFCDF1 pour actions et sélection, papier argenté #F3F5F7 pour Académie et lecture. Accent unique, pas de halo décoratif. Marque V et identité métallique maintenues ; logo définitif existant à réutiliser.
- Photographies réelles : architecture sculpturale, métal, lieux de travail, apprentissage et ville nocturne. Traitement éditorial commun (désaturation à 20 %, contraste local, recadrage par écran). Pas de visuels générés. Les images sont réservées aux contenus qui y gagnent une identité ; les réglages et formulaires restent simples.
- Manrope pour titres, Inter pour lecture dans cette maquette. La décision sur les fontes natives (SF Pro ou intégration des licences OFL vérifiées) reste à valider avant implémentation.
- Navigation conservée en cinq espaces ; une action principale par écran. Listes de contenus et séparateurs plutôt que grilles répétitives. Marges de 22 pt, titres 29–38 pt, rayons continus 12–24 pt, boutons principaux de 52 pt, dock fixe respectant zone de sécurité. Dans le futur code, cibles >= 44 pt, pour les boutons/icônes même lorsque leur dessin est plus petit.
- Mode clair Académie/lecture proposé, pas une préférence utilisateur déjà validée. Veiller au thème système et aux contrastes.

## Motion (à prototyper et valider)
| Interaction | Intention | Proposition |
|---|---|---|
| Sélection onglet | Repère spatial | Trait actif coulissant, 180–220 ms, retour tactile discret |
| Photo → détail | Continuité | Transition de géométrie partagée 260–340 ms ; éviter zoom systématique |
| Nouvelle mission | Orientation | Feuille native, entrée et fermeture standard |
| Sauvegarde/mission terminée | Feedback | Confirmation courte et coche animée, animation finie 180–250 ms |
| Réponse en Académie | Apprentissage | Feedback sur la réponse, progression visuelle cohérente, micro-animation à la validation |
| Veille | Lecture | Fondu de contenu à disponibilité, pas de mouvement en boucle |
| Chargement | Prévisibilité | Squelette discret, arrêt immédiat lors du résultat, alternatives accessibles |
| Reduce Motion | Accessibilité | Aucun zoom/parallaxe, transitions sans déplacement significatif |

Aucune animation n'a été exécutée dans ces PNG. Durées et comportements sont des intentions de design à mesurer, pas des performances constatées.

## Références et décisions
Les addenda réutilisés : 6 décembre DESIGN-SEO-AUTH ; 8 décembre DESIGN-REFERENCE-LIBRARY, DESIGN-RESEARCH-ACCESS et ANTI-AI-SLOP ; 9 décembre CORE-UX-WEB-VALIDATION. Reprise des vidéos déjà indexées : hiérarchie, lois de proximité et similarité, divulgation progressive, labels persistants, actions destructrices séparées, rayons cohérents, états vides actionnables, animation utile, sans superposition décorative. Aucun recopiage de produit existant.

| Référence (lien) | Observation ou statut de consultation | Adaptation |
|---|---|---|
| [Apple HIG / tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars) | documentation consultée | cinq espaces stables, lisibilité, safe areas, natif |
| [Linear](https://linear.app/) | présentation officielle et aperçu visuel de liste | missions sobres, statut, rangées, séparation |
| [Mobbin](https://mobbin.com/) / Duolingo | parcours public repéré ; aperçu du design Duolingo | progression, apprentissage guidé, sans mascotte copiée |
| App Store Today | aperçu visuel | hiérarchie éditoriale, grandes photos et titres lisibles |
| [Aesop](https://www.aesop.com/) / [Pinterest](https://www.pinterest.com/) | aperçu éditorial Aesop retrouvé sur Pinterest ; accès partiel au site, galerie Pinterest indisponible | palette neutre, tactilité photographique, rythme |
| [Pentagram](https://www.pentagram.com/) | présentation consultée | identité typographique, composition, cohérence |
| [Curated](https://curated.design/) | catalogue public consulté | rythme de sections et contraste |
| [Awwwards](https://www.awwwards.com/) | accès direct non confirmé | référence historique, aucune galerie non vue n'est revendiquée |
| [Hevy](https://www.hevyapp.com/) | page de connexion bloquant inspection du produit | pas de revendication d'observation des écrans privés |
| [Behance](https://www.behance.net/), [Dribbble](https://dribbble.com/) | exemples publics repérés | variété de compositions, sans reprendre les interfaces |
| [21st.dev](https://21st.dev/), [shadcn](https://ui.shadcn.com/docs/components/command), [Origin UI](https://originui.com/) | exemples de composants et recherche ; référence Web | recherche, filtres, dock ; pas de dépendance |
| [Magic UI](https://magicui.design/), [Aceternity](https://ui.aceternity.com/) | exemples de liste animée et onglets repérés | transitions de sélection, animation liée à l'action |
| [Codrops](https://tympanus.net/codrops/), [Motion](https://motion.dev/) | exemples de transition image-contenu, layout partagé | passage du visuel au détail |
| [Rive](https://rive.app/) | étude publique Brilliant | feedback de révision, pas de personnage emprunté |
| [Details](https://details.so/), [Design Spells](https://designspells.com/), [Unsection](https://www.unsection.com/), [Supahero](https://supahero.io/) | exemples publics repérés, accès non exhaustif | détails de transition, composition, CTA |
| [Fontshare](https://www.fontshare.com/), [Fontesk](https://fontesk.com/), [Fonts In Use](https://fontsinuse.com/), [Google Fonts](https://fonts.google.com/) | Fontshare partiel/JS, Fontesk repéré ; autres normes et catalogue conservés | choix typographiques, vérification licence avant exécution |
| [Backgrounds Supply](https://backgrounds.supply/), Gradient Lab, [Coolors](https://coolors.co/), [Shadergradient](https://www.shadergradient.co/) | catalogue historique et ressources repérées | palette et matériaux cohérents ; pas de fond animé lourd |
| [GSAP](https://gsap.com/), [Spline](https://spline.design/), [LottieFiles](https://lottiefiles.com/), [Three.js](https://threejs.org/), Motion Primitives, Watermelon UI, Kokonut UI, Bklit UI, Anime.js | références consignées dans workflow et vidéos ; pas d'inspection exhaustive de tous les exemples aujourd'hui | timing, continuité et feedback utiles ; aucune installation |
| Scrollfido, GetLayers, MotionSites, OriginKit, Spell UI, Super Visuals | noms historiques partiellement lisibles, accès ou identités non qualifiés | pas de dépendance ou observation inventée |
| Material 3, WCAG 2.2, Flutter UI | standards historiques et contraintes | priorité Apple pour iOS ; niveaux de contraste, lecture accessible, RTL et réduction du mouvement à tester |

## Photographies
Les originaux ci-dessous proviennent de Pexels. Pinterest sert d'inspiration, pas de banque d'actifs libres de droits. Consultez la [licence Pexels](https://www.pexels.com/license/) et les pages individuelles avant production ; ne pas suggérer de caution commerciale des personnes représentées, ni réutiliser de photographies non autorisées. Les images dans les maquettes sont des recadrages et traitements, pas des images IA.
- Architecture spiralée : https://www.pexels.com/photo/1362025/ (Jan Kroon).
- Architecture argentée / accueil : https://www.pexels.com/photo/34766487/.
- Étude et travail : https://www.pexels.com/photo/6281833/.
- Ville de nuit : https://www.pexels.com/photo/2921139/.
- Clavier : https://www.pexels.com/photo/234800/.
- Infrastructure serveur : https://www.pexels.com/photo/17489156/.
- Métal : https://www.pexels.com/photo/21253718/ (Laura Paredis indiquée dans les métadonnées de l'original).

## Avant toute modification
1. Validation de Kevin : composition, photographie, contraste clair/sombre, hiérarchie, navigation et choix des écrans.
2. Rapprocher liens et fonctions des routes du dépôt actuel, conserver 16 langues, mode invité, exigences d'authentification existantes ; retirer toute proposition non supportée.
3. Décliner états ciblés, Dynamic Type, VoiceOver, RTL, tailles d'écran, contrastes et Reduce Motion ; vérifier les licences.
4. Seulement après accord : transformer les composants SwiftUI existants, sans WebView ni bibliothèque Web et sans dépense. Compiler une seule livraison candidate et rendre visibles les changements sur Limrun.
