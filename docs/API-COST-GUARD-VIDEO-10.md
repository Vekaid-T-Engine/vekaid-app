# Vidéo 10 — Protection contre les dépenses API (26 décembre 2026)

Référence @GUHMP4, durée 84,4 s; analyse des images et sous-titres visibles, pas de transcription audio. 0–8 s : risque d'une facture Anthropic de 2 000 $ évoqué par l'auteur, non vérifié. 42–49 s : limites imposées côté serveur plutôt que sur le téléphone. 51 et 69 s : exemple d'un plafond quotidien par utilisateur (~150 requêtes), pas une valeur à copier. Sources : [OWASP API4:2023](https://api-security.owasp.org/editions/2023/en/0xa4-unrestricted-resource-consumption/), [GitHub workflow_dispatch](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch).

## Applicabilité réelle
Base vidéo 09 : 3811cecdeab078584903321b9126a2e0ad689257, branche work/video-batch-20261226. VEKAID PWA est client-side; aucune API IA publique payante par utilisateur constatée dans ce périmètre. La veille habituelle comporte déjà autorisation GitHub, cooldown et concurrence; Ollama est local. Ne pas les remplacer, ni créer de backend/Cloudflare/service payant seulement pour reproduire la vidéo. Un pilote externe NVIDIA distinct, candidat uniquement, pouvait être déclenché par un push main de son workflow.

## Contrôle ajouté
- Pilote NVIDIA en manuel uniquement, sur main, première tentative uniquement, avec confirmation explicite par exécution et variable repository VEKAID_NVIDIA_ZERO_COST_VERIFIED exactement true. En l'absence de l'une des preuves déclaratives, le job n'est pas lancé. La variable n'est pas activée par ce changement.
- La variable reste absente/false tant qu'un plafond financier ferme sans frais, ou une garantie documentée de gratuité sans dépassement, n'est pas vérifié directement sur le compte fournisseur. Ne pas assimiler une alerte, un nombre de requêtes, des crédits ou une déclaration du client à une garantie. Revérifier la gratuité à chaque exécution autorisée; désactiver la variable si doute.
- Un seul POST sans redirection ni retry; taille JSON bornée à 16 KiB, max_tokens existant 2048, délai 120 s et réponse bornée; pas de publication, pas de modification de données. Le workflow conserve permissions vides et concurrence 1. Les réexécutions via Re-run sont bloquées; un nouveau dispatch autorisé reste possible, donc ce n'est pas un compteur quotidien persistant.
- Aucun appel fournisseur, aucune clé consultée, aucune configuration de facturation modifiée, aucun service ajouté; les missions ordinaires restent indépendantes. Cette protection est dans la branche cumulative, pas sur main tant que non fusionnée.

## Règle universelle
Pour toute future API exposée : authentifier côté serveur, isoler les utilisateurs, réserver atomiquement quota et coût maximum avant l'appel (par utilisateur ET global), plafonner taille, tokens, concurrence, durée, retries; refuser si budget ou compteur non vérifiables. Utiliser plafonds fournisseur et alertes, journaliser uniquement les métadonnées non sensibles; aucune facturation supplémentaire sans autorisation. Tester hors ligne et via doubles de test, notamment concurrence et dépassements; ne jamais simuler un backend absent comme s'il était déployé.

## Preuve locale
Python 3.12.16 : `python3 -B -m unittest discover -s tests -p test_nvidia_pilot.py -v` — 4/4 PASS (0,019 s), réseau et réponse fournisseur simulés : gate statique, clé absente/entrée surdimensionnée, une demande candidate bornée/refus redirection, erreur 429 sans retry. Aucune exécution GitHub Actions du pilote ni vérification du compte de facturation. SHA des deux blobs sources vérifiés avant édition.
