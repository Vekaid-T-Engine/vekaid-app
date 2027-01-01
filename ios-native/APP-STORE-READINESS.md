# VEKAID — préparation App Store et exigences commerciales

Créé le 8 décembre 2026 (Claude). Préparation seulement : **aucune soumission, signature, compte, paiement ni IPA** produits par ce document. Le build 26 reste la référence de recette (SDK 18.5). Les verdicts suivent la grille de Dot : PASS / FAIL / UNVERIFIED / N/A.

## Exigences techniques

| Exigence | Source | État au commit qui ajoute ce fichier | Preuve attendue |
|---|---|---|---|
| Compilé avec le SDK iOS 26 ou plus | [Apple, exigence du 28 avril 2026](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a) | **Préparé, UNVERIFIED** : job `sdk26` du workflow `Native iOS build`, runner gratuit `macos-15-intel` avec Xcode 26.3 et SDK iOS 26.2 (les runners arm64 `macos-26` n'étaient pas disponibles le 8 décembre) ; il refuse un `DTSDKName` inférieur à `iphoneos26` | Log du job : `DTSDKName`, `DTXcode`, tests du paquet et parcours UI verts |
| Apparence iOS 26 des barres système | Conséquence du SDK 26 | **UNVERIFIED** : captures `VEKAID-iOS26-Journey-screens` à comparer aux captures Xcode 16. Le dock historique est un composant VEKAID, pas la barre d'onglets système. `UIDesignRequiresCompatibility` n'est **pas** utilisé : Apple l'annonce comme temporaire | Planche avant/après SDK 16 → 26, décision du propriétaire |
| Manifeste de confidentialité | [Privacy manifest files](https://developer.apple.com/documentation/BundleResources/privacy-manifest-files) | **Ajouté** : `App/PrivacyInfo.xcprivacy`. Pas de suivi publicitaire, aucune donnée collectée déclarée. API à raison requise trouvées dans le code : `UserDefaults` (`CA92.1`), `systemUptime` pour l'animation d'entrée (`35F9.1`), attributs de fichier de la progression Academy (`C617.1`) | Présence dans le bundle vérifiée par le job `sdk26` ; revue de Dot |
| Données collectées (étiquettes « nutrition » App Store Connect) | App Store Connect | **UNVERIFIED, décision propriétaire** : les données restent sur l'appareil ; la connexion GitHub envoie un jeton à GitHub, au nom de l'utilisateur, sans serveur VEKAID. À confirmer avant la saisie des étiquettes | Réponse écrite du propriétaire |
| Chiffrement à l'export | Réglementation export, App Store Connect | **Ajouté** : `ITSAppUsesNonExemptEncryption = NO` (HTTPS et trousseau du système uniquement) | Clé vérifiée par le job `sdk26` |
| Signature de distribution | Apple Developer Program | **FAIL / N/A pour Sideloadly** : aucune signature de distribution | Compte et profil du propriétaire, hors de ce dépôt |
| Suppression de compte (directive 5.1.1(v)) | [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) | **UNVERIFIED pour l’archive** : le retrait du profil local et des éléments Workspace ne démontre ni l’effacement d’un espace entier ni la suppression d’un compte. Confirmer l’absence de création de compte dans la cible publique pour classer l’obligation de suppression de compte N/A ; sinon, vérifier l’effacement de toutes les données liées et les révocations applicables. | — |
| Cible minimale | — | iOS 16.0, inchangé | — |

## Exigences commerciales (addendum App Store du 8 décembre)

| Exigence | État |
|---|---|
| Statut de professionnel (DSA) et coordonnées vérifiées pour l'Union européenne | **Décision et données du propriétaire**, saisies dans App Store Connect ; rien dans le code |
| Small Business Program (15 %) | Facultatif ; éligibilité à vérifier par le propriétaire |
| Texte promotionnel (170 caractères), fiche produit localisée, captures App Store | À rédiger après la validation commerciale ; aucune promesse non livrée |
| Mise en avant éditoriale | Facultative : [dossier FR/EN vidéo 12](release/APP-STORE-FEATURING-VIDEO-12.md), à finaliser après validation du candidat et accord du propriétaire ; non soumis, aucun résultat garanti |
| Écran de mise à jour | Recommandation UX : information non intrusive, report possible. L'écran existant affiche la version et le build (vu sur la recette du build 26) |
| Support et politique de confidentialité publiques | **UNVERIFIED** : URL à fournir dans App Store Connect |

## Ordre proposé

1. Job `sdk26` vert, captures iOS 26 comparées, puis décision du propriétaire sur l'apparence.
2. Revue du manifeste par Dot, puis réponse du propriétaire sur les données collectées.
3. Seulement après la recette du lot de perfectionnement : un candidat IPA unique compilé avec Xcode 26, puis ProofGate.
4. Signature et soumission : comptes et décisions du propriétaire.


## §2.1 – Parcours de revue pour le prochain candidat (à vérifier sur l’IPA exact)

Le mode invité ne demande ni identifiants du propriétaire ni données privées. Tester sur une installation propre avec des données de démonstration :

1. Ouvrir VEKAID, choisir « Explorer sans compte », puis vérifier que l’accès Workspace fonctionne depuis le premier écran.
2. Dans Workspace, utiliser un JSON de test sans donnée personnelle pour vérifier aperçu, import et export. Aucune opération sur les données du propriétaire.
3. Dans Travail, créer une mission de test, ajouter un résultat attendu, fermer puis rouvrir l’application. La mission et son résultat doivent rester accessibles.
4. Dans Académie, ouvrir un parcours et une leçon, puis vérifier que la reprise correspond à la progression enregistrée avec la fixture de test.
5. Dans Profil, vérifier la conservation et le retrait du profil **local**. Ce retrait n’est ni une suppression de compte distant ni une preuve d’isolation des données en production.

GitHub (Device Flow) est un connecteur facultatif, pas un compte VEKAID. Si le prochain candidat inclut une fonctionnalité qui exige une invitation Windows ou un authentifiant, fournir dans les notes App Review un accès de test périssable autorisé ou une démonstration complète acceptée par Apple. Ne jamais transmettre de jeton ni d’identifiants privés dans le dépôt. Statut du parcours complet, d’iPad et de l’accès de revue : **UNVERIFIED** tant que les tests n’ont pas été réalisés sur le build retenu. [Apple, App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/#app-completeness).


## Contrôles de soumission par sous-clause

Référence de code : `7fcf83e4be14b71626556b93319f4102cb4b47dd`. Un PASS marqué « source » se limite à l’élément inspecté. L’app, l’archive et la configuration App Store Connect doivent correspondre à la même release. [Apple, App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/).

| Sous-clause | Verdict | Preuve et opération restante |
|---|---|---|
| 1.1.6 — représentation des données | UNVERIFIED | Les compteurs de mission et mesures Live proviennent de données réelles dans les écrans examinés. Vérifier les autres écrans, leur cache et les données de démonstration. |
| 1.2 — contenu tiers ou généré | UNVERIFIED | Identifier si les contributions sont partagées publiquement. Vérifier filtrage, signalement, blocage et contact pour toute fonctionnalité assujettie. |
| 1.5 — assistance utilisateur | UNVERIFIED | Vérifier les coordonnées dans l’application et l’URL d’assistance de la fiche. |
| 1.6 — sécurité des comptes et fichiers | UNVERIFIED | Vérifier isolation, export, révocation, accès sans compte et configuration réseau sur l’archive. |
| 2.1(a) — expérience finale, accès et services | UNVERIFIED | Suivre les scénarios ci-dessus sur iPhone et iPad. Fournir des données d’essai, un accès valide et un QR si le parcours soumis l’exige. |
| 2.1(b), 2.3.2 — IAP de la sortie gratuite | N/A | Aucun achat prévu dans le périmètre examiné. Requalifier si StoreKit est activé. |
| 2.3.1(a) — Notes for Review | UNVERIFIED | Décrire les modes invité, QR et connecteurs réellement inclus ainsi que leurs conditions d’accès. |
| 2.3.3 — captures en usage | UNVERIFIED | Produire des captures sur la release, avec données d’exemple et parcours utiles. |
| 2.3.4 — aperçus vidéo | UNVERIFIED | Produire les aperçus éventuels à partir d’enregistrements de la release. |
| 2.3.5–2.3.8 — catégorie, âge, nom et textes | UNVERIFIED | Vérifier catégorie, questionnaire, noms localisés, mots-clés, limites de longueur et appropriété des médias. |
| 2.3.9 — droits et données d’exemple | UNVERIFIED | Vérifier droits des médias et anonymisation des comptes représentés. |
| 2.3.10 — mentions tierces | UNVERIFIED | Vérifier les marques et captures, documenter la fonction d’appairage Windows lorsqu’elle apparaît. |
| 2.3.12 — nouveautés | UNVERIFIED | Décrire précisément les fonctionnalités visibles dans la version finalement soumise. |
| 2.4.1 — iPad | UNVERIFIED | `project.yml` cible iPhone et iPad. Vérifier orientation, tailles et clavier sur les appareils déclarés. |
| 2.4.2, 2.5.4 — énergie et arrière-plan | UNVERIFIED | Mesurer l’animation d’entrée, les transitions, la veille et le rafraîchissement Live en contexte. |
| 2.5.1 — API et SDK | UNVERIFIED | Contrôler API publiques, SDK et cible de déploiement sur le Mach-O de l’archive livrable. |
| 2.5.2 — contenu dynamique et code | UNVERIFIED | Vérifier que les imports restent des données et que les liens de mise à jour ne constituent pas une installation de code. |
| 2.5.5 — IPv6 | UNVERIFIED | Recette Veille, GitHub et appairage en IPv6 uniquement. |
| 2.5.9 — gestes et commandes système | UNVERIFIED | Vérifier geste Retour système, rotation et reprise du focus après une navigation. |
| 2.5.14 — caméra | UNVERIFIED | Motif QR présent dans les 16 ressources évaluées. Vérifier permission, refus, indication et retour vers l’entrée manuelle sur appareil. |
| 2.5.15 — accès aux fichiers | UNVERIFIED | Tester les emplacements Fichiers et iCloud dans le sélecteur d’import natif. |
| 2.5.19 — options et modes internes | UNVERIFIED | Vérifier l’absence de ressources propriétaire dans l’archive publique et décrire les fonctionnalités activées. |
| 4.1, 4.2.1–4.2.3 — identité et utilité native | UNVERIFIED | Vérifier provenance du logo et des ressources et démontrer Academy, missions persistées et Workspace en mode invité. |
| 4.7.1–4.7.5 — offres logicielles distantes | UNVERIFIED | Déterminer si la release propose du logiciel distant ou des chatbots relevant de cette règle avant de trancher l’applicabilité de ses sous-clauses. |
| 4.8 — connexion de compte principal | UNVERIFIED | GitHub Device Flow est documenté comme connecteur facultatif. Confirmer les seuls fournisseurs inclus dans la release et, en cas de compte principal tiers, démontrer l’option équivalente, le masquage d’adresse et la collecte minimale. |
| 5.1.1(i) — accès à la politique | FAIL | Lien de politique accessible dans l’app et URL App Store Connect non établis. Finaliser le texte sur les flux réels puis raccorder une URL publique validée aux deux emplacements. |
| 5.1.1(i) — collecte, sous-traitance et conservation | UNVERIFIED | Documenter données traitées, destinataires et équivalence des garanties, rétention, effacement et retrait du consentement. |
| 5.1.1(ii)–(iv) — consentement, minimisation et refus | UNVERIFIED | Tester la caméra, l’appairage, GitHub, les imports et leur parcours alternatif. Cartographier les flux avant toute déclaration de collecte. |
| 5.1.1(v) — données du profil local illisible | PASS (source) | L’effacement confirmé reste proposé tant que des octets de profil sont présents. L’enregistrement est bloqué si le décodage échoue. Vérifier sur l’appareil avec un profil invalide et des données d’un autre espace intactes. |
| 5.1.1(v) — effacement des comptes et jetons | UNVERIFIED | Vérifier l’applicabilité sur la cible publique. Pour tout compte créé, tester initiation dans l’app, données associées, jetons et révocations. La déconnexion GitHub locale et sa révocation amont sont deux opérations distinctes. |
| 5.1.1(vi)–(x) — traitements particuliers | UNVERIFIED | Examiner accès aux identifiants, contrôleurs web, données provenant de tiers, données sensibles et caractère facultatif des renseignements de contact. |
| 5.1.2(i)–(ii) — transmissions, consentement et finalités | UNVERIFIED | Vérifier trafic réel, permissions et partage avec tout tiers, IA comprise. Confronter les constats au manifeste et aux étiquettes App Store. |
| 5.1.2(iii)–(vii) — profilage et sources sensibles | UNVERIFIED | Contrôler SDK et entitlements, accès aux contacts, photos et données sensibles et finalités de ces accès sur la release. |
| 5.1.3–5.1.5 — santé, mineurs, localisation | UNVERIFIED | Confirmer sur la cible publique l’absence ou le traitement conforme de ces surfaces. Documenter le public et la classification. |
| 5.2.1–5.2.5 — propriété et autorisations | UNVERIFIED | Vérifier ressources Academy/Veille, conditions GitHub et autres services, médias, interactions avec produits Apple et absence d’allégation d’approbation. |
| 5.6.1–5.6.4 — avis, éditeur et qualité | UNVERIFIED | Contrôler les mécanismes d’avis, les coordonnées de l’éditeur, la maintenance et la qualité sur la version signée. |

Le présent delta approfondit les règles prioritaires. Il reste à statuer sur les familles spécialisées restantes à partir de la cible commerciale définitive.
