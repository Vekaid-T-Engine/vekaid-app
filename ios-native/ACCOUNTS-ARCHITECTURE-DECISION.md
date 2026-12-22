# VEKAID — comptes, connexion et synchronisation : dossier de décision

État au 7 décembre 2026. **Proposition soumise au propriétaire.** Aucun compte, fournisseur, abonnement ni changement de production n'a été créé pour l'écrire. Rien de ce qui suit n'est implémenté, sauf la section 1.

## 1. Ce qui existe aujourd'hui (vérifié dans le code de `claude/vekaid-product-rectification`)

| Sujet | État réel | Conséquence vue en recette physique (build 25) |
|---|---|---|
| Données | Tout est local : missions, progression Academy, profil, préférences dans `UserDefaults` et fichiers de l'app ; jetons dans le Trousseau (`ARCHITECTURE.md` §3) | Aucune synchronisation Web ↔ mobile, aucune sauvegarde liée à un compte |
| Connexion GitHub | Device Flow, **identité seulement**, portée vide imposée (`GitHubAuth-SETUP.md`) ; lecture facultative des dépôts publics de l'utilisateur | « La connexion GitHub ne change rien » : elle ne personnalise rien et ne synchronise rien |
| Apple, Google | Absents | Pas de bouton : c'est conforme à la règle « aucune connexion simulée » |
| Export / import | Sauvegardes JSON locales (Academy, missions, Workspace v21) | Continuité manuelle possible, non automatique |
| Contenu du propriétaire | Guardian, projets et agents, tableau de ses PR, instantané GitHub de son espace privé visibles par tous | **Corrigé dans ce lot** : masqués par défaut derrière « Espace interne VEKAID » (`NativeInternalSpace.swift`). Ce n'est **pas** un contrôle d'accès : ces données sont déjà publiques dans le dépôt |

## 2. Contrainte décisive : la distribution actuelle

L'app est installée par **Sideloadly avec un identifiant Apple gratuit** (recette). Deux faits limitent le budget 0 € :

- **Sign in with Apple exige l'adhésion payante à l'Apple Developer Program** (réponse d'un ingénieur Apple DTS : [forum 766107](https://developer.apple.com/forums/thread/766107)). Avec un compte gratuit, la capacité n'est pas disponible.
- **La publication sur l'App Store exige aussi cette adhésion.** Son prix n'est pas revérifié ici ; c'est un abonnement annuel, donc **hors budget sans décision du propriétaire**.
- Les guides Apple ([App Review 4.8](https://developer.apple.com/app-store/review/guidelines/#login-services), à revérifier à la date de soumission) imposent une option de connexion respectueuse de la vie privée, comme Sign in with Apple, dès qu'une app sur l'App Store propose une connexion tierce comme Google. **Apple et Google vont donc ensemble, au moment de la publication, pas avant.**

Conclusion : **aucun bouton Apple ne peut fonctionner avant l'adhésion.** Le montrer serait une connexion simulée, ce qui est interdit.

## 3. Options d'architecture multi-utilisateur

Critères demandés : sécurité, coût réel, durabilité, maintenabilité, confidentialité, portabilité, limites gratuites, commercialisation future.

| Option | Connexion | Données et sync | Coût réel | Risques et limites | Avis |
|---|---|---|---|---|---|
| **A. Local d'abord + compte facultatif (recommandée)** | Invité par défaut ; GitHub déjà en place ; Google puis Apple quand l'adhésion existe | Les données restent sur l'appareil ; la sync s'ajoute ensuite par un fournisseur ci-dessous, avec export/import inchangés | 0 € tant que la sync n'est pas ouverte | Pas de sync tant qu'aucun fournisseur n'est validé | Respecte le mode hors ligne, aucune perte, aucun nouveau prestataire immédiat |
| B. CloudKit, base privée de chaque utilisateur | Compte iCloud de l'appareil | Sync Apple ; les données privées comptent dans l'iCloud de l'utilisateur ([CKContainer](https://developer.apple.com/documentation/cloudkit/ckcontainer)) | Pas de serveur à payer ; **exige l'adhésion payante** (capacité iCloud) | Apple seulement : pas de sync avec la version Web, pas de portabilité hors Apple | Bon complément iPhone après adhésion, pas une base commune Web + mobile |
| C. Firebase Spark | Apple, Google, GitHub, anonyme | Firestore ; quotas gratuits d'environ 50 000 lectures et 20 000 écritures par jour, 1 Gio stocké ([tarifs](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans), à revérifier) | 0 € sous les quotas ; au-delà, passage obligatoire à l'offre payante | **Nouveau prestataire** (Google), SDK tiers dans l'app, données hors UE selon région, confidentialité et Privacy Manifest à revoir | Possible, mais décision propriétaire et revue de confidentialité d'abord |
| D. Supabase Free | Apple, Google, GitHub | PostgreSQL avec règles par ligne (RLS) | 0 € | **Projet mis en pause après 7 jours de faible activité** ([doc](https://supabase.com/docs/guides/platform/free-project-pausing.md)) : inacceptable pour des clients | À écarter |
| E. Serveur VEKAID sur infrastructure gratuite existante | À construire | Base PostgreSQL gratuite (cf. étude LEA : Neon) + API maison | 0 € en apparence | Sécurité, mises à jour, sauvegardes et mise en veille à notre charge ; disproportionné à ce stade | À écarter maintenant |

## 4. Modèle de données cible (option A, quel que soit le fournisseur choisi ensuite)

- **Identifiant** : un `accountID` aléatoire, propre à VEKAID, jamais l'identifiant GitHub/Apple/Google. Chaque fournisseur est une *liaison* révocable vers ce compte.
- **Espace par compte** : profil, préférences, objectifs, progression Academy, missions, projets, intégrations. Le mode invité garde un espace local `guest`.
- **Migration sûre des données locales existantes** : à la première connexion, proposer « rattacher mes données locales à ce compte » ; copie, vérification (comptes et empreintes, comme le kit LEA `compare`), puis seulement bascule ; l'original reste jusqu'à confirmation. **Les données du propriétaire ne sont jamais écrasées.**
- **Écritures idempotentes** : chaque modification porte un identifiant ; un rejeu ne duplique rien. Conflits : dernière écriture par champ, sauf progression Academy (union des révisions, comme l'import v23 existant).
- **Isolation** : toutes les clés de stockage préfixées par compte ; déconnexion = l'espace se ferme, rien n'est montré à l'utilisateur suivant ; test d'isolation entre deux comptes fictifs (scénario C).
- **Export, suppression de compte** : export JSON complet ; suppression locale immédiate ; suppression distante quand un fournisseur existe (exigence App Store pour les apps avec création de compte).

## 5. GitHub : ce que « réel » veut dire

| Étape | Aujourd'hui | Cible |
|---|---|---|
| Authentification / identification | Device Flow, profil public | Inchangé |
| Autorisation | Portée vide | Toujours minimale. Les dépôts publics ne demandent aucune portée ; un dépôt **privé** exige la portée `repo` d'une OAuth App (lecture **et** écriture de tous les dépôts privés : trop large). Pour les dépôts privés, préférer une **GitHub App** avec permissions en lecture seule sur les dépôts choisis par l'utilisateur. **Décision propriétaire** : création de la GitHub App, gratuite |
| Ressources affichées | Dépôts publics de l'utilisateur, sur demande | Profil, dépôts et organisations autorisés, PR, issues, activité **de l'utilisateur connecté uniquement**, jamais ceux du propriétaire |
| États | Partiels | Non connecté, connecté, autorisation requise, synchronisation, synchronisé, erreur, permissions insuffisantes, aucune ressource ; actualiser, révoquer |
| Personnalisation | Aucune | Proposer des missions à partir des langages des dépôts, de façon visible et modifiable |

Ce lot GitHub ne demande ni compte payant ni serveur : il peut être construit dès accord, sans attendre l'option de sync.

## 6. Écrans de connexion professionnels

- Boutons **officiels** uniquement : `SignInWithAppleButton` (AuthenticationServices) ; Google selon ses [règles de marque](https://developers.google.com/identity/branding-guidelines) ; GitHub avec son logo officiel. Pas de logo approximatif.
- Un bouton n'apparaît que si son infrastructure fonctionne dans **cette** build. Les maquettes ChatGPT servent à comprendre les parcours, pas de design final.
- Parcours : invité → bénéfice expliqué → choix du fournisseur → consentement → personnalisation (profil : débutant, étudiant, technicien, développeur, professionnel IT, reconversion cybersécurité) → première action utile.

## 7. Ce que le propriétaire doit décider

1. **Valider l'option A** (local d'abord, compte facultatif) comme cadre.
2. **GitHub App** en lecture seule pour les dépôts privés choisis : oui / non.
3. **Apple Developer Program** : prix et date à vérifier par vous ; il conditionne Apple, CloudKit, TestFlight et l'App Store. Tant qu'il n'est pas pris : pas de bouton Apple, ni Google sur l'App Store.
4. **Fournisseur de sync** (B ou C) : seulement après 1 et 3, avec une revue de confidentialité.
5. **« Espace interne VEKAID »** : garder ce réglage d'affichage, ou retirer complètement ces écrans de la version commerciale (version interne séparée).

## 8. Owner decisions of 7 December (afternoon) and what follows

| Decision | Done in this lot | Next step |
|---|---|---|
| Apple: keep the requirement, activate it with the right Apple Developer account, no spending, no button for now | Prerequisites below; `NativeAccounts.Provider.apple` stays unoffered until `VEKAIDSignInWithAppleEnabled` is true in a build that has the entitlement (unit test) | Owner: Developer Program membership when chosen |
| Real VEKAID accounts, independent of GitHub, guest mode kept, Google sign-in prepared, local storage kept | `NativeAccounts.swift` + tests: VEKAID identifier, provider links, separate key space per account, guest keys unchanged, guest → account copy that verifies and never overwrites or deletes | **Done 7 December (step 1):** missions, local profile and learner profile are read and written in the active space (`NativeAccounts.activeSpace`); guest keeps today's keys; `NativeAccountSpaceJourneyTests` (two fresh accounts on one device). No sign-in yet, so the space is guest in the app; choosing a space is not authentication. **Step 2 (7 December, same day):** every personal store follows the active space, through one function, `NativeAccounts.personalFolder`, for files:
- files: Academy progress, legacy workshop, release checklist, skill evidence, local Live reports, manual availability, workspace;
- keychain: GitHub identity, GitHub App, Live device pairing;
- `UserDefaults`: missions, local profile, learner profile.

Device settings stay global: language, accessibility, reduced motion, onboarding seen, internal-space setting, public briefing cache. Guest keeps today's paths and keychain items. **This is local separation, not authentication:** anyone holding the unlocked device can switch space once sign-in exists, as with any local app. Real multi-user access needs a provider sign-in (Google, GitHub, later Apple) and server-side rules (Firebase study). Next: Google sign-in once the Firebase project exists, then real sync |
| Read-only GitHub App, the user picks the repositories | `GITHUB-APP.md`, `GitHubApp*.swift`, tests; dormant until registered | Owner: register the app (§2 of `GITHUB-APP.md`) |
| Study and isolated tests of Firebase Spark | `firebase/FIREBASE-STUDY.md`, rules + 8/8 tests on the emulator, mutation check | Owner: decisions in §5 of the study |
| Commercial / internal separation | `BUILD-VARIANTS.md` (architecture) | Implement the variant once validated |

## 9. Sign in with Apple: prerequisites

1. **Apple Developer Program** membership, paid and annual: owner decision. The price is to be checked on Apple's site the day of the decision; it is not guessed here.
2. App ID `com.vekaid.app` with the **Sign in with Apple** capability, and the matching entitlement `com.apple.developer.applesignin = ["Default"]` in the app's signed build. The current Sideloadly recipe signs with a free Apple ID, which cannot carry it.
3. With Firebase: a **Services ID**, a **Sign in with Apple key** (`.p8`) registered in the Firebase console, never in Git, the IPA or a journal; the domain verification Firebase asks for.
4. In the app: Apple's own `SignInWithAppleButton` (AuthenticationServices), a nonce (SHA-256) passed to Firebase, handling of the "Hide My Email" relay address, and of the name given only at first sign-in.
5. Account deletion: when a user deletes their account, revoke the Apple token through Apple's REST API (server side, with the key) as App Review asks. That requires a backend function, which needs Firebase Blaze or another server: **a cost decision** to be taken with point 1.
6. Activation: add `VEKAIDSignInWithAppleEnabled = true` only in the build that has the entitlement; the button then appears, never before.

## 10. Google sign-in: prerequisites (no cost)

1. Firebase project on Spark, no billing account (owner, `FIREBASE-STUDY.md` §5). Google sign-in enabled in Firebase Authentication.
2. The iOS OAuth client ID that Firebase creates, and its reversed form as a URL scheme in Info.plist; `VEKAIDGoogleClientID` set only in builds that carry them.
3. Google's official button and sign-in SDK (GoogleSignIn + FirebaseAuth through Swift Package Manager), in line with Google's branding rules. Both add entries to the Privacy Manifest.
4. App Store: when Google sign-in ships on the App Store, Apple's login-services guideline applies. That is why Google and Apple are planned for the same App Store release (§2).
5. Scenario tests with two fictional Google accounts that are not the owner's: isolation (C), sync between two devices (D), sign-out shows nothing of the account, deletion removes the data.
