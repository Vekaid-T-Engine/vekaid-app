import Foundation
import SwiftUI

private final class GuardianNoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

@MainActor
struct GuardianAuditsView: View {
    private enum Phase { case idle, loading, ready, unavailable, rateLimited, invalid }
    @State private var phase = Phase.idle
    @State private var report: GuardianReport?
    @State private var request: Task<Void, Never>?
    @State private var generation = UUID()

    var body: some View {
        List {
            Section("Audits du code") {
                Text("Guardian consulte les audits publics de VEKAID sur GitHub. Ces rapports ne mesurent ni ton iPhone ni l’état de tes agents.")
                    .foregroundStyle(.secondary)
                Button(action: refresh) {
                    Label("Consulter les audits sur GitHub", systemImage: "arrow.clockwise")
                }.disabled(phase == .loading)
                if phase == .loading {
                    ProgressView("Consultation de GitHub…")
                    Button("Annuler", role: .cancel, action: cancel)
                }
                switch phase {
                case .idle: Text("Aucun audit consulté pour l’instant.")
                case .unavailable: Text(report == nil ? "GitHub est indisponible. Réessaie plus tard." :
                        "GitHub est indisponible. Le dernier résultat consulté est affiché ci-dessous.")
                case .rateLimited: Text("Limite GitHub atteinte. Aucune relance automatique.")
                case .invalid: Text("Réponse GitHub non reconnue. Aucun résultat n’a été remplacé.")
                case .ready, .loading: EmptyView()
                }
                if let url = URL(string: GuardianAuditSource.history) {
                    Link("Historique officiel du workflow", destination: url)
                }
            }
            if let report {
                Section("Dernière consultation") {
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(report.checkedAt.formatted(date: .abbreviated, time: .shortened)).monospacedDigit()
                            if context.date.timeIntervalSince(report.checkedAt) > 900 {
                                Text("Résultats conservés en mémoire. Actualise pour vérifier s’ils ont changé.")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    if report.audits.isEmpty {
                        Text("GitHub ne renvoie aucun audit pour ce workflow.")
                    } else {
                        LabeledContent("Réussis", value: report.passed.formatted())
                        LabeledContent("Échoués", value: report.failed.formatted())
                        LabeledContent("Autres états", value: report.other.formatted())
                    }
                }
                if !report.audits.isEmpty {
                    Section("Dernier audit de main dans les résultats") {
                        if let main = report.latestMain { auditRow(main) }
                        else { Text("Aucun audit de main dans les résultats reçus.") }
                    }
                    Section("Historique reçu") {
                        ForEach(report.audits) { audit in auditRow(audit) }
                    }
                }
            }
        }
        .navigationTitle("VEKAID Guardian")
        .onDisappear { cancel() }
    }

    private func auditRow(_ audit: GuardianAudit) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            let display = status(audit.state)
            Label(display.0, systemImage: display.1).font(.subheadline.weight(.semibold))
            Text(audit.branch).font(.subheadline)
                .accessibilityLabel("Branche : \(audit.branch)")
            Text(audit.updatedAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption).monospacedDigit().foregroundStyle(.secondary)
            TimelineView(.periodic(from: .now, by: 60)) { context in
                if context.date.timeIntervalSince(audit.updatedAt) > 36 * 3600 {
                    Text("Audit ancien : plus de 36 heures").font(.caption).foregroundStyle(.secondary)
                }
            }
            if let sha = audit.sha {
                Text("Commit : \(sha)").font(.caption.monospaced()).foregroundStyle(.secondary)
            }
            if let url = audit.link {
                Link("Ouvrir le rapport GitHub", destination: url)
                    .accessibilityHint("Rapport du workflow pour la branche \(audit.branch)")
            }
        }.padding(.vertical, 4)
    }

    private func status(_ state: GuardianAudit.State) -> (LocalizedStringKey, String) {
        switch state {
        case .passed: return ("Réussi", "checkmark.circle")
        case .failed: return ("Échec", "exclamationmark.circle")
        case .running: return ("En cours", "clock")
        case .cancelled: return ("Annulé", "xmark.circle")
        case .skipped: return ("Ignoré", "minus.circle")
        case .unknown: return ("État inconnu", "questionmark.circle")
        }
    }

    private func cancel() {
        generation = UUID()
        request?.cancel()
        request = nil
        if phase == .loading { phase = report == nil ? .idle : .ready }
    }

    private func refresh() {
        guard phase != .loading, let endpoint = URL(string: GuardianAuditSource.endpoint) else { return }
        let token = UUID()
        generation = token
        phase = .loading
        request = Task {
            defer { if generation == token { request = nil } }
            do {
                let result = try await Self.fetch(endpoint)
                guard generation == token, !Task.isCancelled else { return }
                report = result
                phase = .ready
            } catch {
                guard generation == token, !Task.isCancelled else { return }
                switch error {
                case GuardianAuditSource.Failure.rateLimited: phase = .rateLimited
                case GuardianAuditSource.Failure.invalid, is DecodingError: phase = .invalid
                default: phase = .unavailable
                }
            }
        }
    }

    private nonisolated static func fetch(_ endpoint: URL) async throws -> GuardianReport {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 15
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.urlCredentialStorage = nil
        config.urlCache = nil
        let session = URLSession(configuration: config, delegate: GuardianNoRedirect(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        var query = URLRequest(url: endpoint, cachePolicy: .reloadIgnoringLocalCacheData)
        query.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (bytes, result) = try await session.bytes(for: query)
        guard let http = result as? HTTPURLResponse, http.url == endpoint else {
            throw GuardianAuditSource.Failure.unavailable
        }
        try GuardianAuditSource.validateHTTP(status: http.statusCode, bytes: http.expectedContentLength,
            rateRemaining: http.value(forHTTPHeaderField: "X-RateLimit-Remaining"), mediaType: http.mimeType)
        var buffer = Data()
        for try await byte in bytes {
            guard buffer.count < GuardianAuditSource.maxBytes else { throw GuardianAuditSource.Failure.invalid }
            buffer.append(byte)
        }
        return try GuardianAuditSource.decode(buffer, now: Date())
    }
}
