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
| Suppression de compte (directive 5.1.1(v)) | [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) | **N/A aujourd'hui** : aucun compte en ligne n'est créé ; les espaces locaux se suppriment (`NativeWorkspaceDeletionJourneyTests`). Devient obligatoire avec une connexion Apple ou Google réelle (voir `ACCOUNTS-ARCHITECTURE-DECISION.md`, section 9) | — |
| Cible minimale | — | iOS 16.0, inchangé | — |

## Exigences commerciales (addendum App Store du 8 décembre)

| Exigence | État |
|---|---|
| Statut de professionnel (DSA) et coordonnées vérifiées pour l'Union européenne | **Décision et données du propriétaire**, saisies dans App Store Connect ; rien dans le code |
| Small Business Program (15 %) | Facultatif ; éligibilité à vérifier par le propriétaire |
| Texte promotionnel (170 caractères), fiche produit localisée, captures App Store | À rédiger après la validation commerciale ; aucune promesse non livrée |
| Mise en avant éditoriale | Facultative, après validation |
| Écran de mise à jour | Recommandation UX : information non intrusive, report possible. L'écran existant affiche la version et le build (vu sur la recette du build 26) |
| Support et politique de confidentialité publiques | **UNVERIFIED** : URL à fournir dans App Store Connect |

## Ordre proposé

1. Job `sdk26` vert, captures iOS 26 comparées, puis décision du propriétaire sur l'apparence.
2. Revue du manifeste par Dot, puis réponse du propriétaire sur les données collectées.
3. Seulement après la recette du lot de perfectionnement : un candidat IPA unique compilé avec Xcode 26, puis ProofGate.
4. Signature et soumission : comptes et décisions du propriétaire.
