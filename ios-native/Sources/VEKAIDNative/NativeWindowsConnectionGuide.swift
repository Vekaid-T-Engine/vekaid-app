import SwiftUI

struct NativeWindowsConnectionGuide: View {
    let language: NativeShellLocale
    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ french: String, _ english: String) -> String { fr ? french : english }
    private let download = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/archive/refs/heads/fix/native-guided-learning.zip")!

    var body: some View {
        NativeProductCanvas {
            Text(tr("Connecte ton ordinateur Windows à ton iPhone pour consulter ses statistiques en lecture seule. Aucun compte GitHub ni commande PowerShell n’est nécessaire.", "Connect your Windows computer to your iPhone to read its statistics. No GitHub account or PowerShell commands are needed."))
                .foregroundStyle(.secondary)
            NativeProductGroup(tr("1. Télécharger sur le PC", "1. Download on your PC")) {
                Text(tr("Ouvre ce lien sur ton ordinateur Windows, pas sur l’iPhone. Télécharge l’archive publique, vérifie sa provenance VEKAID, extrais-la avec l’Explorateur puis ouvre le dossier extrait.", "Open this link on your Windows computer, not the iPhone. Download the public archive, verify its VEKAID origin, extract it with File Explorer and open the extracted folder."))
                ShareLink(item: download) {
                    Label(tr("Envoyer le lien au PC", "Share download link to PC"), systemImage: "square.and.arrow.up")
                }
                Link(tr("Voir le téléchargement", "Open download"), destination: download)
                Text(tr("Ouvre VEKAID-Connect.cmd. Si Windows affiche « not digitally signed », le script téléchargé est bloqué avant le lancement. Le bouton d’aide sur le PC explique comment vérifier le fichier et la stratégie, sans désactiver les protections.", "Open VEKAID-Connect.cmd. If Windows says “not digitally signed”, the downloaded script was blocked before launch. The PC help explains how to verify the file and policy without disabling protection.")).font(.footnote)
            }
            NativeProductGroup(tr("2. Préparer le réseau privé", "2. Prepare the private network")) {
                Text(tr("Installe Python 3 et Tailscale si l’assistant Windows le demande. Connecte Tailscale sur le PC et l’iPhone au même réseau privé autorisé. VEKAID n’utilise pas d’adresse publique.", "Install Python 3 and Tailscale if the Windows assistant requests them. Sign in to Tailscale on the PC and iPhone on the same authorized private network. VEKAID does not use a public endpoint."))
                Link("Tailscale", destination: URL(string: "https://tailscale.com/download")!)
                Link("Python", destination: URL(string: "https://www.python.org/downloads/windows/")!)
            }
            NativeProductGroup(tr("3. Générer un QR privé", "3. Generate a private QR")) {
                Text(tr("Dans VEKAID Connect sur Windows : vérifier les prérequis, démarrer le service, activer HTTPS privé si nécessaire, puis générer l’invitation. L’assistant indique si le composant QR gratuit manque. Le lien reste utilisable sans QR.", "In VEKAID Connect on Windows: check prerequisites, start the service, enable private HTTPS if needed, then generate an invitation. The assistant indicates if the free QR component is missing. The link still works without a QR."))
                Text(tr("L’invitation est valable cinq minutes, pour un seul appareil. Ne la partage pas.", "An invitation lasts five minutes and is single-use. Do not share it.")).font(.footnote)
            }
            NativeProductGroup(tr("4. Associer l’iPhone", "4. Pair your iPhone")) {
                Text(tr("Reviens à Live Intelligence. Choisis Scanner un QR, vise le PC, puis touche Associer cet appareil. Tu peux aussi coller le lien privé. Accepte l’accès réseau local si iOS le demande.", "Return to Live Intelligence. Choose Scan a QR, point at the PC, then tap Pair this device. You can also paste the private link. Allow local network access if iOS requests it."))
                Text(tr("Si rien ne s’affiche : vérifie que Tailscale est connecté sur les deux appareils, que le service Windows est démarré et regénère une invitation expirée. Aucune statistique n’est inventée.", "If nothing appears: check Tailscale on both devices, ensure the Windows service is running, and regenerate an expired invitation. No statistics are fabricated.")).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(tr("Connecter Windows", "Connect Windows"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
