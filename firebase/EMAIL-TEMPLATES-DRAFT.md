# Modèles d’e-mails Firebase — brouillon local (non appliqué)

État : **préparation locale uniquement**. Rien n’a été modifié dans la console Firebase, dans les règles, dans les DNS ou dans la facturation. Ce document ne remplace pas une recette sur iPhone réel.

## Cadre

- Projet : `vekaid-3c84f` (plan Spark gratuit, aucune dépense supplémentaire).
- Flux concernés : vérification d’adresse (`VERIFY_EMAIL`) et réinitialisation de mot de passe (`PASSWORD_RESET`), envoyés par `NativeEmailAuth.sendOobCode`.
- L’app transmet déjà la langue choisie via l’en-tête `X-Firebase-Locale` (16 langues de l’interface).
- Firebase remplace `%LINK%`, `%EMAIL%` et `%DISPLAY_NAME%` selon le modèle. Ne jamais modifier, raccourcir ou réécrire `%LINK%` : le lien doit rester exactement celui fourni par Firebase.
- Ne jamais coller de vrai lien d’action, de code `oobCode` ou de jeton dans un ticket, un test ou ce fichier.
- La console Firebase ne permet pas toujours de modifier tout le corps des modèles standards, et un bouton HTML/logo cliquable exige une configuration d’envoi autorisée et un backend de confiance. Ne pas affirmer qu’un modèle personnalisé est actif avant vérification dans la console.
- La délivrabilité (spam, réputation du domaine d’envoi, SPF/DKIM) ne dépend pas de l’app : à vérifier sur une boîte de test réelle, sans changer DNS ni acheter de domaine sans accord du propriétaire.

## Modèle — Vérification d’adresse (FR)

- Objet : `Confirme ton adresse e-mail VEKAID`
- Corps :

```text
Bonjour,

Tu as créé un compte VEKAID avec l’adresse %EMAIL%.
Pour activer ton espace, confirme ton adresse avec le lien sécurisé ci-dessous :

%LINK%

Le lien expire au bout d’un certain temps. Si tu n’es pas à l’origine de cette demande, ignore cet e-mail : aucun compte ne sera activé sans confirmation.

L’équipe VEKAID
```

## Modèle — Vérification d’adresse (EN)

- Subject: `Confirm your VEKAID email address`
- Body:

```text
Hello,

You created a VEKAID account with %EMAIL%.
To activate your space, confirm your address using the secure link below:

%LINK%

The link expires after a while. If you did not request this, ignore this email: no account is activated without confirmation.

The VEKAID team
```

## Modèle — Réinitialisation du mot de passe (FR)

- Objet : `Réinitialise ton mot de passe VEKAID`
- Corps :

```text
Bonjour,

Tu as demandé à modifier le mot de passe de ton compte VEKAID (%EMAIL%).
Pour choisir un nouveau mot de passe, utilise le lien sécurisé ci-dessous :

%LINK%

Si tu n’as pas fait cette demande, tu peux ignorer cet e-mail. Ton mot de passe ne sera pas modifié.

L’équipe VEKAID
```

## Modèle — Réinitialisation du mot de passe (EN)

- Subject: `Reset your VEKAID password`
- Body:

```text
Hello,

You asked to change the password for your VEKAID account (%EMAIL%).
To choose a new password, use the secure link below:

%LINK%

If you did not make this request, you can ignore this email. Your password will not be changed.

The VEKAID team
```

## Autres langues (ar, de, es, hi, id, it, ja, ko, nl, pt, ru, tr, vi, zh-Hans)

Les libellés de l’interface sont complets dans les 16 langues, mais les modèles Firebase ne sont pas encore rédigés/validés pour ces 14 langues. Avant toute activation :

1. faire relire les traductions par un locuteur natif ;
2. conserver `%LINK%` et `%EMAIL%` inchangés ;
3. vérifier que la langue reçue correspond à la langue choisie dans l’app (`X-Firebase-Locale`) ;
4. tester chaque langue sur une boîte de test réelle, sans compte fictif de production.

## Recette obligatoire avant de déclarer un modèle actif

- Créer un compte de test autorisé avec une adresse maîtrisée par le propriétaire.
- Vérifier l’objet, l’expéditeur, le contenu, la langue et le placement (boîte de réception et indésirables).
- Ouvrir le lien reçu : il mène à l’action Firebase puis l’app revérifie l’état serveur (`lookup` avec `emailVerified`).
- Vérifier le renvoi (limite de débit), la réinitialisation, puis la connexion avec le nouveau mot de passe et le refus de l’ancien.
- Supprimer ensuite le compte de test si le propriétaire l’autorise ; ne jamais capturer ni committer le lien ou le mot de passe.

Aucune ligne ci-dessus n’est cochée : la validation reste à faire sur iPhone réel avec la configuration Firebase approuvée.
