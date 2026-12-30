import SwiftUI
import Network

struct InvitationPresenceView: View {
    let french: Bool
    @Environment(\.scenePhase) private var phase
    @State private var browser: NWBrowser?
    @State private var generation = UUID()
    @State private var status = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(french ? "Facultatif avec un compagnon compatible. Active Bonjour dans les options de dépannage du PC. Le QR reste nécessaire." : "Optional with a compatible companion. Enable Bonjour in PC troubleshooting options. The QR code is still required.")
                .font(.footnote)
            Button {
                if browser == nil { start() } else { stop("") }
            } label: {
                Label(browser == nil ? (french ? "Rechercher une invitation" : "Find an invitation") : (french ? "Arrêter" : "Stop"),
                      systemImage: "antenna.radiowaves.left.and.right")
            }
            if !status.isEmpty { Text(status).font(.footnote) }
        }
        .onDisappear { stop("") }
        .onChange(of: phase) { if $0 == .background { stop("") } }
        .task(id: generation) {
            guard browser != nil else { return }
            let expected = generation
            do { try await Task.sleep(nanoseconds: 15_000_000_000) } catch { return }
            guard expected == generation else { return }
            stop(french ? "Aucune annonce détectée. Utilise le QR." : "No announcement found. Use the QR code.")
        }
    }

    private func start() {
        let expected = UUID()
        let service = NWBrowser(for: .bonjour(type: "_vekaid-pair._tcp", domain: "local."), using: .tcp)
        generation = expected
        browser = service
        status = french ? "Recherche sur le réseau local…" : "Searching the local network…"
        service.browseResultsChangedHandler = { results, _ in
            guard !results.isEmpty else { return }
            Task { @MainActor in
                guard expected == generation else { return }
                stop(french ? "Annonce détectée. Scanne le QR de ton propre PC pour confirmer." : "Announcement detected. Scan your own PC’s QR code to confirm.")
            }
        }
        service.stateUpdateHandler = { state in
            if case .failed = state {
                Task { @MainActor in
                    guard expected == generation else { return }
                    stop(french ? "Recherche indisponible. Utilise le QR." : "Search unavailable. Use the QR code.")
                }
            }
        }
        service.start(queue: .main)
    }

    private func stop(_ message: String) {
        generation = UUID()
        browser?.cancel()
        browser = nil
        status = message
    }
}
