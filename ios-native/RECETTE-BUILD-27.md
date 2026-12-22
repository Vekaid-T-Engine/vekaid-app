# VEKAID build 27 — recette physique du propriétaire

**Candidat :** IPA non signé 1.0.0 (27), source `7384bec`, run 48291437415, artefact `VEKAID-iPhone-unsigned` (disponible jusqu'au 8 janvier 2027).
- SHA-256 de l'IPA : `000b4602c1f79eb35f0dc3708f9697c61c1d8d18a6a237ef23827c4481bfe7c0`.
- Analyse ProofGate de Dot (9 décembre) : candidat pour **signature personnelle seulement** ; App Store N/A.
- Retour arrière : build 26 (puis build 25).

**Avant l'installation (ASUS) :**
1. Télécharger l'artefact.
2. Vérifier l'empreinte : `Get-FileHash VEKAID.ipa -Algorithm SHA256` doit donner la valeur ci-dessus.
3. Installer avec Sideloadly, comme le build 26.

Cocher chaque point **sur l'iPhone**. Noter OK, KO (avec une capture) ou « non testé ».

## 1. Premier contact
- [ ] L'icône graphite avec le V argenté s'affiche, puis l'écran de lancement.
- [ ] À la première ouverture, l'onboarding propose « Explorer sans compte » et « Choisir un objectif ».
- [ ] Sans mission, l'accueil affiche une phrase qui explique à quoi sert l'app.

## 2. Accueil (lots 1 et 4)
- [ ] Un seul bloc ressort, « Prochaine action » ; « Pour vous » vient juste en dessous.
- [ ] L'accès rapide ne répète plus Travail et Académie ; Live et Workspace s'ouvrent.
- [ ] En faisant défiler, tout le contenu passe au-dessus du dock, rien n'est bloqué dessous.

## 3. Dock (lot 5, iOS 26)
- [ ] Sur iOS 26 : le dock a l'aspect verre du système, teinté graphite, et reste lisible sur tous les écrans.
- [ ] Le glisser du doigt d'une icône à l'autre sélectionne bien la section où le doigt est relâché.
- [ ] Réglages → Accessibilité → **Réduire la transparence** : le dock devient opaque.
- [ ] **Augmenter le contraste** : le dock devient opaque, avec un contour plus marqué.
- [ ] Un appui long sur une icône du dock affiche son nom en grand (affichage agrandi).

## 4. Langues (lot 2)
- [ ] Profil → Langue : passer en anglais. Veille affiche alors les articles **en anglais**, même avec l'iPhone en français.
- [ ] Revenir au français.
- [ ] Essayer au moins une langue de droite à gauche (arabe) : l'interface passe en miroir.

## 5. Academy (lots 2 et 4)
- [ ] Les parcours (certifications, métiers, preuves de compétences) sont regroupés ; langue et sauvegarde sont dans une section à part.
- [ ] Chaque fiche montre son état avec une icône : coche pleine si déjà étudiée, cercle pointillé sinon.
- [ ] Répondre juste à une question : une **vibration de réussite** se fait sentir et la date de révision s'affiche.
- [ ] Répondre faux : vibration d'avertissement.
- [ ] Le titre d'Académie reste net en défilant, sans texte qui passe dessous.

## 6. Travail et Studio (lots 3 et 4)
- [ ] Créer une mission : une vibration de réussite à l'enregistrement.
- [ ] Toucher deux fois très vite « Ajouter » ne crée **qu'une** mission.
- [ ] Studio : les quatre modules sont visibles au-dessus du dock, sans relief appuyé.
- [ ] Créer un projet Image, puis relancer l'app : il est toujours là.

## 7. Accessibilité
- [ ] Réglages → Accessibilité → Taille du texte au maximum : l'accueil reste lisible, le mot « INTELLIGENCE » n'est pas coupé.
- [ ] **VoiceOver** : parcourir l'accueil et le dock. Chaque élément est annoncé et rien n'est muet.
- [ ] Réduire les animations : le radar est figé et rien ne s'anime inutilement.

## 8. GitHub (non attesté jusqu'ici)
- [ ] Entrée GitHub (Travail → Accès rapide, ou recherche « GitHub ») : connexion par code d’appareil dans Safari, puis **retour dans l'app**. Noter si l'identité apparaît.

## Retour
Envoyer la liste cochée, avec les captures des KO, à ChatGPT ou dans le journal. Je corrigerai les KO dans un lot ciblé, sans nouvel IPA pour un détail mineur.
