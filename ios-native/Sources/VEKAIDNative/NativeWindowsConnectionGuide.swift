import SwiftUI

struct NativeWindowsConnectionGuide: View {
    let language: NativeShellLocale
    var onInvitation: ((String) -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var scanning = false
    @State private var scanned: String?
    @State private var blocked = false
    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ french: String, _ english: String) -> String { fr ? french : english }
    private let download = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/raw/9a6dad6b7835e9a98ea597c8985e2bec0a070519/downloads/VEKAID-Connect-1.2-RC.zip")!
    private let help = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/blob/9a6dad6b7835e9a98ea597c8985e2bec0a070519/docs/CONNECT-WINDOWS-RC.md")!

    private let archiveDigest = "706dda6469569aaf700038c93b7022f11f88e6536829bd19a2db3750e667a06f"
    private var setupMessage: String {
        [
            "VEKAID Connect 1.2 RC · Windows",
            download.absoluteString,
            tr("Extrais le ZIP puis ouvre VEKAID-Connect.cmd. Si Windows bloque le fichier, arrête-toi. Garde les protections actives.",
               "Extract the ZIP and open VEKAID-Connect.cmd. If Windows blocks it, stop. Keep security protections enabled."),
            tr("Connecte le PC et l’iPhone au même réseau Tailscale autorisé. Choisis Connecter mon iPhone et garde le QR privé.",
               "Connect the PC and iPhone to the same authorized Tailscale network. Choose Connect my iPhone and keep the QR private."),
            "SHA-256 · " + archiveDigest,
            help.absoluteString
        ].joined(separator: "\n\n")
    }

    var body: some View {
        NativeProductCanvas(ambientMotion: true) {
            NativeEditorialFeature(title: tr("Ton PC, sur ton iPhone", "Your PC, on your iPhone"),
                                   asset: "ApprovedServers", icon: "desktopcomputer", height: 156)
            Text(tr("Consulte l’activité de ton ordinateur en privé : mémoire, processeur, stockage et température. VEKAID ne contrôle pas ton PC.", "Privately view your computer’s memory, CPU, storage and temperature. VEKAID cannot control your PC."))
                .foregroundStyle(.secondary)
            NativeUXPanel(title: tr("1. Installer sur le PC", "1. Install on your PC"), icon: "arrow.down.circle", emphasized: true) {
                Text(tr("Envoie le lien à ton PC, ouvre-le sur Windows et télécharge la petite archive VEKAID Connect. Aucun dépôt GitHub à cloner.", "Send the link to your PC, open it on Windows and download the small VEKAID Connect archive. No GitHub repository to clone."))
                ShareLink(item: setupMessage) {
                    Label(tr("Envoyer le kit et les étapes au PC", "Send setup link and steps to PC"), systemImage: "doc.text")
                        .font(.headline)
                }
                ShareLink(item: download) {
                    Label(tr("Envoyer le téléchargement au PC", "Send download to PC"), systemImage: "square.and.arrow.up")
                        .font(.headline)
                }
                Link(tr("Télécharger VEKAID Connect 1.2 RC", "Download VEKAID Connect 1.2 RC"), destination: download)
                DisclosureGroup(tr("Windows signale un script non signé", "Windows reports an unsigned script"), isExpanded: $blocked) {
                    Text(tr("Arrête l’installation. Vérifie que le ZIP provient du dépôt officiel. Sur un PC géré ou si une signature est exigée, demande une version approuvée. Ne modifie pas les protections Windows.", "Stop setup. Verify the ZIP comes from the official repository. On a managed PC or where signatures are required, request an approved version. Keep Windows protections enabled."))
                    Text("SHA-256 · VEKAID-Connect-1.2-RC.zip").font(.caption.bold())
                    Text(verbatim: archiveDigest).font(.caption.monospaced()).textSelection(.enabled)
                    Text(tr("Une empreinte identique vérifie le contenu du ZIP. Elle ne remplace pas une signature Windows.", "A matching digest verifies ZIP contents. It does not replace a Windows signature.")).font(.footnote)
                    Link(tr("Consulter la procédure de vérification", "Read the verification steps"), destination: help)
                }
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
                #if os(iOS)
                if onInvitation != nil {
                    Button { scanned = nil; scanning = true } label: {
                        Label(tr("Scanner le QR du PC", "Scan PC QR code"), systemImage: "qrcode.viewfinder")
                    }.buttonStyle(.borderedProminent)
                }
                #endif
                Text(tr("La détection locale ne prouve pas l’identité du PC. Vérifie que le QR ou le lien privé provient de ton ordinateur.", "Local discovery cannot verify the PC’s identity. Check that the QR or private link comes from your computer.")).font(.footnote)
                Text(tr("Une fois le QR lu, confirme Associer cet appareil dans Live Intelligence. Si la caméra est indisponible, utilise le lien privé dans Autres méthodes de connexion.", "After scanning, confirm Pair this device in Live Intelligence. If the camera is unavailable, use the private link under Other pairing methods."))
                Text(tr("Invitation à usage unique, valable cinq minutes. Ne l’envoie à personne. Les statistiques s’actualisent quand Live Intelligence est ouvert et le PC accessible.", "Single-use invitation, valid for five minutes. Do not send it to anyone. Statistics refresh while Live Intelligence is open and the PC is reachable."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            DisclosureGroup(tr("Reprendre une connexion existante", "Resume an existing connection")) {
                Text(tr("Rouvre VEKAID-Connect.cmd depuis le dossier déjà extrait, dans le même compte Windows. Si le service fonctionne déjà, garde-le ouvert. Vérifie Tailscale, reviens dans Live Intelligence et reprends les actualisations. Un nouveau QR n’est utile que si la clé est refusée ou si tu changes de PC.",
                        "Reopen VEKAID-Connect.cmd from the extracted folder using the same Windows account. If the service is already running, keep it open. Check Tailscale, return to Live Intelligence and resume updates. Pair again only if the key is rejected or you change PCs."))
                if onInvitation != nil {
                    Button(tr("Retour à Live Intelligence", "Return to Live Intelligence")) { dismiss() }
                }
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
        #if os(iOS)
        .onChange(of: phase) { next in
            if next == .background { scanned = nil; scanning = false }
        }
        .sheet(isPresented: $scanning, onDismiss: {
            guard phase == .active, let value = scanned, let onInvitation else { return }
            scanned = nil
            onInvitation(value)
            dismiss()
        }) {
            NativeInvitationScanner(language: language) { candidate in
                guard phase == .active, let accepted = NativeInvitationCandidate.accepted(candidate) else { return }
                scanned = accepted
                scanning = false
            }
        }
        #endif
    }
}
