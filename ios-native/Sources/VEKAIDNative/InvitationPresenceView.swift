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
            stop(NativeInvitationPresence.message(.timedOut, french: french))
        }
    }

    private func start() {
        let expected = UUID()
        let service = NWBrowser(for: .bonjour(type: "_vekaid-pair._tcp", domain: "local."), using: .tcp)
        generation = expected
        browser = service
        status = NativeInvitationPresence.message(.searching, french: french)
        service.browseResultsChangedHandler = { results, _ in
            guard !results.isEmpty else { return }
            Task { @MainActor in
                guard expected == generation else { return }
                // Presence is informational only: never feed results into pairing or credentials.
                stop(NativeInvitationPresence.message(.detected, french: french))
            }
        }
        service.stateUpdateHandler = { state in
            switch state {
            case .failed, .waiting:
                Task { @MainActor in
                    guard expected == generation else { return }
                    stop(NativeInvitationPresence.message(.unavailable, french: french))
                }
            default:
                break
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
