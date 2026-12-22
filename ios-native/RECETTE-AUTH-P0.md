# Recette iPhone · Firebase et Google

## Préparer une révision vérifiable

Conserver le mode invité et les archives ordinaires sans les identifiants Firebase et Google. Le ZIP Appetize cible le simulateur. L’IPA non signée cible iPhoneOS ARM64. Aucun des deux ne démontre à lui seul une connexion réelle.

1. Relever le SHA complet de la tête de #177 et le SHA de l’arbre. Vérifier la CI iOS intégrale, les deux séries de captures, les vidéos de lancement et les contrôles de sécurité. Pour une compilation de PR, comparer l’arbre du merge temporaire avec celui de la tête.
2. Obtenir une revue indépendante du même SHA, notamment de toutes les étapes de compilation et de publication, des scripts Python et de la portée des secrets. Interrompre en cas de modification. Conserver le nom du réviseur et la référence de la revue.
3. Le responsable du dépôt peut alors épingler ce SHA dans la variable VEKAID_REVIEWED_NATIVE_SHA. Lancer manuellement Native iPhone IPA sur la branche de #177 avec reviewed_sha identique. Un champ vide produit un candidat ordinaire. Retirer la variable après usage. Ne pas modifier les deux secrets existants pour cette opération.
4. Le dépôt est public. Toute personne pouvant télécharger l’IPA configurée peut extraire ces paramètres client. Avant ce déclenchement confirmer explicitement cette diffusion. Si elle est refusée, conserver le build ordinaire et préparer une installation privée. Ne jamais embarquer de compte de service, secret OAuth ou jeton utilisateur.
5. Contrôler le fichier source-commit.txt et le SHA-256 de l’IPA téléchargée. Utiliser Sideloadly sur le PC de confiance pour signer personnellement cette IPA. Préserver le bundle com.vekaid.app et les schémas URL. En cas de conflit avec une installation, sauvegarder les données et interrompre avant désinstallation ou remplacement. Un bundle modifié peut être refusé par Google ou changer l’accès au trousseau.

## Parcours sur appareil avec le propriétaire

Utiliser une adresse autorisée que le propriétaire contrôle. Garder les modèles standard Firebase. Ne pas créer de compte fictif en production. Ne jamais capturer identifiants, cookies, URL de retour, liens de récupération ou informations personnelles. Ne saisir la session Google que dans la feuille système.

| Contrôle | Critère de réussite |
|---|---|
| Invité | Ouvrir une mission témoin et repérer le mode invité. Aucun compte exigé. |
| Création e-mail | Vérifier les bornes 14, 15, 4096 et 4097, la saisie sans troncature, le collage et le gestionnaire. Ne valider côté serveur qu’une inscription volontaire. |
| Vérification | Refus avant validation, lien reçu, renvoi volontaire et confirmation après ouverture. Vérifier le retour dans le bon espace. |
| Connexion et récupération | Fermer la session, vérifier l’espace invité, demander le lien de réinitialisation et se reconnecter. Les anciens mots de passe restent acceptés par le formulaire de connexion. |
| Google | Vérifier annulation, retour exact au schéma inversé suivi de /oauthredirect, puis connexion et déconnexion. Google utilise OAuth avec PKCE et openid. Une même adresse ne fusionne pas automatiquement les identités Google et Firebase. |
| Isolement et réseau | Refuser le rattachement invité, vérifier les espaces séparés et la persistance après relance. Hors ligne, aucune création ou suppression présentée comme réussie. |
| Suppression | Uniquement sur un compte dont la destruction est expressément autorisée. Export préalable. Vérifier le renouvellement Secure Token, le contrôle du sujet, la suppression Firebase puis locale, l’absence de session et la conservation des autres espaces. |

Les restrictions de clé restent inchangées. Vérifier séparément Identity Toolkit et Secure Token avec le bundle réellement signé avant toute décision. X-Ios-Bundle-Identifier est une déclaration, sans valeur d’attestation. En cas de refus, conserver uniquement le code d’erreur expurgé et arrêter la recette. Ne pas élargir les restrictions.

## Consigner les résultats

Pour chaque parcours, noter date, SHA, build, modèle, version iOS, bundle effectif, statut, preuve expurgée et limite. Distinguer transport simulé, trousseau réel du simulateur, réseau réel et iPhone. Un test non exécuté reste non vérifié. Aucun achat, déploiement, changement de facturation ou fusion dans cette procédure.

## Incidents du run 50110650588

Le job iOS 18 a dépassé le délai de deux requêtes successives sur le paywall. Le test recherche désormais les deux états terminaux par une seule requête, impose leur exclusivité et vérifie l’accès aux plans ou l’indisponibilité. iOS 26 a perdu la réponse d’accessibilité au lancement de B avant le contrôle des données. Chaque lancement A/B/A utilise ses propres requêtes, après confirmation de l’état du processus. Les tests gardent la durée maximale initiale par parcours. Les captures autorisées sont récupérables même après un échec. La cause interne des blocages de testmanagerd reste indéterminée.
