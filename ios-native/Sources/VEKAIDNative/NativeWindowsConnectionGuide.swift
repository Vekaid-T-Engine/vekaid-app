import SwiftUI

struct NativeWindowsConnectionGuide: View {
    let language: NativeShellLocale
    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ french: String, _ english: String) -> String { fr ? french : english }
    private let download = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/raw/9a6dad6b7835e9a98ea597c8985e2bec0a070519/downloads/VEKAID-Connect-1.2-RC.zip")!
    private let help = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/blob/9a6dad6b7835e9a98ea597c8985e2bec0a070519/docs/CONNECT-WINDOWS-RC.md")!

    var body: some View {
        NativeProductCanvas(ambientMotion: true) {
            NativeEditorialFeature(title: tr("Ton PC, sur ton iPhone", "Your PC, on your iPhone"),
                                   asset: "ApprovedServers", icon: "desktopcomputer", height: 156)
            Text(tr("Consulte l’activité de ton ordinateur en privé : mémoire, processeur, stockage et température. VEKAID ne contrôle pas ton PC.", "Privately view your computer’s memory, CPU, storage and temperature. VEKAID cannot control your PC."))
                .foregroundStyle(.secondary)
            NativeUXPanel(title: tr("1. Installer sur le PC", "1. Install on your PC"), icon: "arrow.down.circle", emphasized: true) {
                Text(tr("Envoie le lien à ton PC, ouvre-le sur Windows et télécharge la petite archive VEKAID Connect. Aucun dépôt GitHub à cloner.", "Send the link to your PC, open it on Windows and download the small VEKAID Connect archive. No GitHub repository to clone."))
                ShareLink(item: download) {
                    Label(tr("Envoyer le téléchargement au PC", "Send download to PC"), systemImage: "square.and.arrow.up")
                        .font(.headline)
                }
                Link(tr("Télécharger VEKAID Connect 1.2 RC", "Download VEKAID Connect 1.2 RC"), destination: download)
                Text(tr("Dans Téléchargements : clic droit sur le ZIP → Extraire tout → ouvrir le dossier → double-cliquer sur VEKAID-Connect.cmd. Cette version d’essai n’est pas signée ; si Windows bloque un fichier, utilise le guide de vérification ci-dessous. Ne désactive jamais les protections.", "In Downloads: right-click the ZIP → Extract All → open the folder → double-click VEKAID-Connect.cmd. This trial is unsigned; if Windows blocks a file, use the verification guide below. Never disable protection."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            NativeUXPanel(title: tr("2. Connecter mon iPhone", "2. Connect my iPhone"), icon: "lock.shield", emphasized: false) {
                if Bundle.main.object(forInfoDictionaryKey: "NSBonjourServices") != nil {
                    InvitationPresenceView(french: fr)
                }
                Text(tr("Dans VEKAID Connect, clique sur le grand bouton Connecter mon iPhone. L’assistant vérifie Python et Tailscale, lance le service et prépare le QR. Autorise uniquement les demandes que tu comprends.", "In VEKAID Connect select the large Connect my iPhone button. It checks Python and Tailscale, starts the service and prepares the QR. Approve only requests you understand."))
                Text(tr("Si nécessaire, installe Python et Tailscale depuis leurs sites officiels. Connecte Tailscale sur les deux appareils au même réseau privé autorisé. Laisse la fenêtre du service ouverte.", "If needed, install Python and Tailscale from their official sites. Sign in to the same authorized private network on both devices. Keep the service window open."))
                    .font(.footnote).foregroundStyle(.secondary)
                Link(tr("Installer Tailscale sur l’iPhone", "Install Tailscale on iPhone"), destination: URL(string: "https://tailscale.com/download")!)
            }
            NativeUXPanel(title: tr("3. Scanner et associer", "3. Scan and pair"), icon: "qrcode.viewfinder", emphasized: false) {
                Text(tr("Reviens à Live Intelligence, touche Scanner un QR, vise le code affiché sur ton PC et confirme Associer cet appareil. Si la caméra est indisponible, colle le lien privé dans VEKAID.", "Return to Live Intelligence, tap Scan a QR, point at the code on your PC and confirm Pair this device. If the camera is unavailable, paste the private link in VEKAID."))
                Text(tr("Le QR reste nécessaire même si une annonce locale est détectée ; l’annonce ne prouve pas l’identité du PC.", "The QR code is still required even if a local announcement is detected; the announcement does not prove the PC’s identity."))
                    .font(.footnote).foregroundStyle(.secondary)
                Text(tr("Invitation à usage unique, valable cinq minutes. Ne l’envoie à personne. Les statistiques s’actualisent quand Live Intelligence est ouvert et le PC accessible.", "Single-use invitation, valid for five minutes. Do not send it to anyone. Statistics refresh while Live Intelligence is open and the PC is reachable."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            NativeProductGroup(tr("Besoin d’aide ?", "Need help?")) {
                Link(destination: help) {
                    NativeUXRoute(title: tr("Guide Windows et dépannage", "Windows guide and troubleshooting"), icon: "questionmark.circle",
                                  detail: tr("Fichier bloqué, prérequis, QR expiré ou connexion perdue.", "Blocked files, prerequisites, expired QR or lost connection."))
                }.buttonStyle(.plain)
                Text(tr("Aucune statistique n’est inventée. Le rapport hors ligne reste accessible sans association.", "Statistics are never fabricated. The offline report is available without pairing."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(tr("Connecter Windows", "Connect Windows"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
