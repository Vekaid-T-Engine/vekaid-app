# VEKAID Native · Connexion, comptes et abonnements : ce qui marche et ce qu'il reste à activer

État au 13 décembre 2026 (PR #177).

- Budget : 0 €.
- Rien n'a été acheté, souscrit ni créé chez un prestataire.
- Aucun prix définitif n'est fixé.

## 1. Ce qui est implémenté et vérifiable dès maintenant

| Élément | Fichiers | Ce qui est réel | Test |
|---|---|---|---|
| **Accueil premium** | `NativeOnboardingView.swift`, `NativeCommerceCopy.swift` | Orbite historique avec le V argenté, promesse, trois valeurs à balayer, objectif, mode invité et « J'ai déjà un compte », dans les 16 langues. Les valeurs s'empilent aux grandes tailles de texte. Animation coupée avec Réduire les animations. | `NativeCommercialExperienceJourneyTests`, `NativeOnboardingJourneyTests` (inchangés), capture `40-Accueil-Premium` |
| **Écran de connexion** | `NativeSignInView.swift` | Ordre : bouton officiel Apple (`SignInWithAppleButton`), Google, puis invité. Un fournisseur non configuré est grisé, avec sa raison ; aucune connexion simulée. | captures `41-Connexion`, `45-Connexion-Arabe` |
| **Comptes VEKAID** | `NativeAccountSession.swift` (`NativeAccountRegistry`) | Voir le détail ci-dessous. | `NativeCommerceTests` |
| **Connexion Google** | `NativeGoogleOAuth` | OAuth 2.0 avec PKCE (S256) dans la feuille système `ASWebAuthenticationSession`. Ni SDK, ni secret, portée `openid` seule. Le `sub` est lu par l'API `userinfo` de Google, puis les jetons sont jetés. | vecteur RFC 7636, `state`, redirection, corps du jeton |
| **Abonnements StoreKit 2** | `NativeSubscriptionStore.swift` | Offres gratuite, mensuelle et annuelle. Prix et période fournis par StoreKit, jamais écrits dans l'app ; économie annuelle calculée à partir des deux prix. Achat, restauration (`AppStore.sync`), gestion (`manageSubscriptionsSheet`), droits vérifiés, mention de renouvellement, environnement affiché. | `NativeSubscriptionStoreKitTests` (test hébergé, `SKTestSession`), `NativeCommerceTests` |
| **Configuration StoreKit locale** | `StoreKit/VEKAIDStoreKitTest.storekit`, `project.yml` (schéma `VEKAID` › Run) | Groupe « VEKAID Premium », produits `com.vekaid.app.premium.monthly` et `.yearly`. **Les prix 4,99 et 39,99 sont des valeurs de test, pas des prix décidés.** | idem |
| **Compte et abonnement** (onglet Profil) | `NativeAccountCenterView.swift` | Invité ou compte, déconnexion, suppression avec confirmation, état de la synchronisation, Premium, confidentialité, assistance. | capture `42-Compte-Invite`, `43-Premium-Offres`, `44-Confidentialite` |

Détail des comptes VEKAID :

- Un compte n'est créé qu'après une réponse réelle d'Apple ou de Google.
- Chaque compte a un identifiant VEKAID propre et un espace de données isolé (`NativeAccounts`).
- **Données de l'invité :** si l'utilisateur l'accepte, elles sont copiées dans le compte et la copie est vérifiée. Les originales ne sont jamais déplacées ni effacées.
- **Déconnexion :** l'app revient à l'espace invité.
- **Suppression du compte :** elle efface les clés, dossiers et éléments du trousseau de ce compte, et seulement les siens.

## 2. Séparation des environnements

| Environnement | Produits | Achats | Ce que l'app affiche |
|---|---|---|---|
| Xcode (schéma `VEKAID`, Run) et tests hébergés | Fichier `.storekit` local | Fictifs, rien n'est débité | Bandeau « Environnement de test StoreKit » |
| Simulateur de la CI, Appetize, Sideloadly | Aucun : rien n'est publié | Impossibles | « Offres indisponibles ici », bouton S'abonner désactivé |
| Sandbox (TestFlight) | App Store Connect | Comptes sandbox, rien n'est débité | Bandeau de test (environnement `Sandbox`) |
| Production (App Store) | App Store Connect | Réels | Aucun bandeau |

L'environnement provient de `AppTransaction.environment`. Quand StoreKit ne peut pas le dire, l'app le considère comme non-production.

## 3. Ce que le propriétaire doit faire pour l'activation réelle

Ces étapes ont un coût ou demandent une décision : rien n'est fait sans accord.

1. **Apple Developer Program (payant, annuel).**
   - Il conditionne Sign in with Apple, StoreKit en sandbox et en production, TestFlight et l'App Store.
   - Le prix est à vérifier sur le site d'Apple le jour de la décision.
2. **Sign in with Apple** (après le point 1) :
   - capacité sur l'App ID `com.vekaid.app` ;
   - droit `com.apple.developer.applesignin` dans la build signée ;
   - clé `VEKAIDSignInWithAppleEnabled = true` dans l'Info.plist de cette build uniquement : le bouton devient alors actif.
3. **Google** (gratuit) :
   - créer un client OAuth « iOS » dans Google Cloud Console pour `com.vekaid.app` ;
   - renseigner `VEKAIDGoogleClientID` (forme `…apps.googleusercontent.com`) dans l'Info.plist de la build ;
   - ajouter le logo officiel « G » selon les règles de marque de Google, fichier fourni par Google : l'app n'en dessine pas d'approximatif ;
   - sur l'App Store, la règle 4.8 impose Sign in with Apple dès que Google est proposé, donc Apple et Google partent ensemble.
4. **Abonnements dans App Store Connect** (après le point 1) :
   - créer le groupe et les deux produits avec les mêmes identifiants ;
   - décider des prix réels, du contenu Premium et de l'essai éventuel ;
   - accepter l'accord « Paid Apps » et renseigner les informations bancaires et fiscales ;
   - **tant que le contenu Premium n'est pas défini, ne pas soumettre l'abonnement** : la règle 3.1.2 exige une valeur continue.
5. **Pages publiques** :
   - politique de confidentialité, à renseigner dans `VEKAIDPrivacyPolicyURL` ;
   - assistance, à renseigner dans `VEKAIDSupportURL`.
   - Ces deux liens n'acceptent qu'une adresse https et ne sont jamais inventés par l'app.
6. **Synchronisation entre appareils** : choix du fournisseur (`ACCOUNTS-ARCHITECTURE-DECISION.md` §3). D'ici là, l'app affiche « non activée » et propose l'export.
7. **Révocation du jeton Apple à la suppression du compte** : il faut une fonction serveur avec la clé Sign in with Apple, ce qui représente un coût. La suppression locale fonctionne déjà.

## 4. Références consultées

- Apple Human Interface Guidelines : *Sign in with Apple*, *In-app purchase*, *Onboarding*, *Text fields*.
- App Store Review Guidelines :
  - 3.1.1 (restauration) ;
  - 3.1.2 (abonnements) ;
  - 4.8 (services de connexion) ;
  - 5.1.1(v) (suppression de compte).
- RFC 7636 (PKCE) ; guide Google « OAuth 2.0 for iOS & Desktop Apps ».
- Bibliothèque de références fournie par le propriétaire (`VEKAID_REFERENCES_ORIGINALES`) :
  - accueil minimal et structure de connexion Apple / Google / invité ;
  - paywall mensuel / annuel avec restauration ;
  - vidéo des « 3 glass menus » : le surlignage élastique a été repris pour le choix de l'offre.
- **Non repris :** la marque, la palette violette et les tarifs des références.

## 5. Email accounts and GitHub: activation (added 15 December 2026)

**Implemented and tested in code** (`NativeEmailAuth.swift`, `NativeEmailAuthView.swift`, `NativeEmailAuthTests`):

- Create an account with an email address. The address must be verified before the VEKAID account opens.
- Sign in, forgotten password. The messages never reveal whether an address has an account.
- Session kept in the keychain of the account's space.
- Sign-out.
- Deletion at Firebase, then on the device.
- Consented migration of guest data.

It uses Firebase Authentication's REST API on the free **Spark** plan, with no SDK and no billing account. Checked limits in `firebase/FIREBASE-STUDY.md`; re-check before release.

**To activate (owner, free):**

1. Create the Firebase project (Spark, no card) and enable *Email/Password* in Authentication.
2. Restrict the Web API key to the iOS app `com.vekaid.app` in Google Cloud: API restrictions to Identity Toolkit and Token Service. The key identifies the project and is not a secret; restricting it prevents misuse.
3. Customise the verification and reset email templates (sender, VEKAID name, the 16 languages if wanted).
4. Put `VEKAIDFirebaseWebAPIKey` in the Info.plist of the build that carries it (`project.yml`, `INFOPLIST_KEY_…` or an xcconfig). The screens then become active, with no other change.

**GitHub (optional, never required to use VEKAID):** the Device Flow and its public client ID already exist (`Config/github-oauth-client-id.txt`). To offer "Continue with GitHub", decide whether the commercial build should carry `VEKAIDGitHubOAuthClientID`. The OAuth app currently belongs to the owner's account. A dedicated "VEKAID" GitHub organisation is recommended before release.

**Proof levels** (ProofGate): see `STORE-READINESS.md` §1.

| Flow | Interface | Code tested | External configuration | Real use | On device |
|---|---|---|---|---|---|
| Apple | Done | Done | Missing (Developer Program) | No | No |
| Google | Done | Done | Missing (client ID) | No | No |
| GitHub | Done | Done (existing flow) | Client ID not in the commercial build | No | No |
| Email | Done | Done | Missing (Firebase project) | No | No |
