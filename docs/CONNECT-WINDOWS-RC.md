# VEKAID Connect — guide Windows (version d'essai)

VEKAID Connect permet de lire les statistiques de votre ordinateur sur votre iPhone, sans commande à distance, sans port public, sans abonnement VEKAID nécessaire. Python 3 et Tailscale sont requis ; vérifiez les conditions de Tailscale pour votre usage.

1. Téléchargez [VEKAID-Connect-1.2-RC.zip](../downloads/VEKAID-Connect-1.2-RC.zip) depuis le dépôt officiel VEKAID. Dans l'Explorateur Windows, ouvrez Téléchargements, clic droit sur le ZIP, **Extraire tout**, puis ouvrez le dossier extrait. Double-cliquez sur **VEKAID-Connect.cmd**.
2. Cliquez **Connecter mon iPhone**. Si Python ou Tailscale manque, utilisez les liens officiels affichés, puis réessayez. Connectez Tailscale sur le PC et le téléphone au même réseau privé autorisé. L'assistant lance le service existant si nécessaire, vérifie le protocole et demande votre autorisation avant de configurer HTTPS privé ou d'installer le lecteur QR facultatif. Ne fermez pas la fenêtre du service pendant l'utilisation.
3. Sur iPhone : VEKAID → Veille → Live Intelligence → Scanner un QR → Associer cet appareil. Si le QR n'est pas disponible, utilisez le lien privé copié dans VEKAID (Autres méthodes de connexion). L'invitation expire après cinq minutes et ne fonctionne qu'une fois. Ne la publiez ni par messagerie non sûre ni en capture.
4. Si l'écran affiche des données anciennes, vérifiez que le PC est accessible et que les deux appareils restent sur Tailscale. L'actualisation se fait pendant que Live Intelligence est ouvert (normalement toutes les 15 secondes). Le rapport hors ligne est un fichier distinct.

## Bonjour facultatif

Après avoir créé une invitation, ouvre les options de dépannage et active Bonjour uniquement sur un réseau de confiance. Les appareils du réseau peuvent voir la présence du PC et son nom d’hôte. L’annonce utilise l’outil Apple signé dns-sd.exe s’il est disponible dans le dossier Bonjour de Program Files. Elle ne contient pas le lien privé. Clique à nouveau pour arrêter. En cas d’indisponibilité, utilise directement le QR. Tailscale et la confirmation restent nécessaires.

## Si Windows bloque le lancement

Cette archive de recette n'est pas signée Authenticode. Ne désactivez ni SmartScreen, ni antivirus, ni stratégie PowerShell. Avant d'ouvrir un fichier, vérifiez le SHA-256 du ZIP dans [VEKAID-Connect-1.2-RC.zip.sha256](../downloads/VEKAID-Connect-1.2-RC.zip.sha256) et son origine dans ce dépôt. Dans Téléchargements, clic droit sur le ZIP → Propriétés ; sur un PC personnel avec la stratégie RemoteSigned, l'utilisateur peut décider de débloquer **uniquement ce ZIP vérifié** avant extraction si l'option existe. Faites une nouvelle extraction. Pour AllSigned ou un PC administré, demandez à l'administrateur une version approuvée ; n'utilisez pas Bypass. En cas d'incertitude, n'exécutez pas le fichier.

## Dépannage

- Python/Tailscale manquant : liens officiels dans Aide et options de dépannage. Aucune réinstallation nécessaire si l'assistant les reconnaît.
- Réseau : connectez les deux appareils, vérifiez que le PC est en ligne. Refusez toute ouverture publique Funnel ou modification d'une configuration Serve existante.
- Service bloqué : ouvrez les options de dépannage ; si une autre application occupe le port, ne la fermez pas automatiquement. Décrivez le message à l'assistance sans transmettre de jeton ou de rapport privé.
- Le QR est expiré : cliquez à nouveau sur Connecter mon iPhone. Les données restent indisponibles jusqu'à réception d'un relevé valide.
- Pour interrompre la surveillance, fermez la fenêtre du service local. Déconnecter dans l'app retire la clé locale de l'iPhone. Pour retirer l'autorisation côté PC, consultez la documentation technique ou l'administrateur du réseau.

Sources: [Python](https://www.python.org/downloads/windows/), [Tailscale](https://tailscale.com/download), [documentation du bridge](LIVE-INTELLIGENCE.md). Aucun test sur un Windows réel ne doit être déduit de la présence de cette archive de recette.
