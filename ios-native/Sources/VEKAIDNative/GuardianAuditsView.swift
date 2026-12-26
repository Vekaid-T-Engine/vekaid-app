import Foundation
import SwiftUI
import UniformTypeIdentifiers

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
    let language: NativeShellLocale
    private func tr(_ key: NativeGuardianCopy.Key) -> String {
        NativeGuardianCopy.text(key, language.identifier)
    }
    private enum Phase { case idle, loading, ready, unavailable, rateLimited, invalid }
    @State private var phase = Phase.idle
    @State private var report: GuardianReport?
    @State private var request: Task<Void, Never>?
    @State private var generation = UUID()
    @State private var choosingReport = false
    @State private var localReport: String?
    @State private var invalidLocalReport = false

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            VEKAIDSection(tr(.audits)) {
                Text(tr(.disclosure))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("guardian-disclosure")
                Button(action: refresh) {
                    Label(tr(.refresh), systemImage: "arrow.clockwise")
                }
                .accessibilityIdentifier("guardian-refresh")
                .disabled(phase == .loading)
                if phase == .loading {
                    ProgressView(tr(.loading))
                    Button(tr(.cancel), role: .cancel, action: cancel)
                }
                switch phase {
                case .idle: Text(tr(.idle))
                case .unavailable:
                    Text(tr(.unavailable))
                    if report != nil { Text(tr(.stale)).foregroundStyle(.secondary) }
                case .rateLimited: Text(tr(.rateLimited))
                case .invalid: Text(tr(.invalid))
                case .ready, .loading: EmptyView()
                }
                if let url = URL(string: GuardianAuditSource.history) {
                    Link(tr(.allAudits), destination: url)
                }
            }
            if let report {
                VEKAIDSection(tr(.checked)) {
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(dateLabel(report.checkedAt)).monospacedDigit()
                            if context.date.timeIntervalSince(report.checkedAt) > 900 {
                                Text(tr(.stale))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    if report.audits.isEmpty {
                        Text(tr(.empty))
                    } else {
                        LabeledContent(tr(.passedCount), value: report.passed.formatted(.number.locale(language.locale)))
                        LabeledContent(tr(.failedCount), value: report.failed.formatted(.number.locale(language.locale)))
                        LabeledContent(tr(.otherCount), value: report.other.formatted(.number.locale(language.locale)))
                    }
                }
                if !report.audits.isEmpty {
                    VEKAIDSection(tr(.main)) {
                        if let main = report.latestMain { auditRow(main) }
                        else { Text(tr(.noMain)) }
                    }
                    VEKAIDSection(tr(.history)) {
                        ForEach(report.audits) { audit in auditRow(audit) }
                    }
                }
            }
            VEKAIDSection(tr(.inspection)) {
                Text(tr(.tasksUnavailable)).foregroundStyle(.secondary)
                if let url = URL(string: "https://chatgpt.com/schedules") {
                    Link(tr(.openTasks), destination: url)
                }
                // Keep identifier modifiers on individual controls, not on the disclosure group.
                DisclosureGroup(tr(.analysis)) {
                    Text(tr(.unreviewed)).foregroundStyle(.secondary)
                    Button { choosingReport = true } label: {
                        Label(tr(.importReport), systemImage: "doc.badge.plus")
                    }
                    .accessibilityIdentifier("guardian-local-report-import")
                    if invalidLocalReport {
                        Text(tr(.invalidReport)).accessibilityAddTraits(.updatesFrequently)
                    }
                    if let localReport {
                        Text(verbatim: localReport).textSelection(.enabled)
                    }
                }
            }
        }
        .fileImporter(isPresented: $choosingReport, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                localReport = try GuardianLocalAnalysis.read(url)
                invalidLocalReport = false
            } catch {
                if (error as? CocoaError)?.code != .userCancelled { invalidLocalReport = true }
            }
        }
        .navigationTitle("VEKAID Guardian")
        .onDisappear { cancel() }
    }

    private func auditRow(_ audit: GuardianAudit) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            let display = status(audit.state)
            Label(tr(NativeGuardianCopy.stateKey(audit.state)), systemImage: display).font(.subheadline.weight(.semibold))
            Text(verbatim: audit.branch).font(.subheadline)
                .accessibilityLabel(tr(.branch) + ": " + audit.branch)
            Text(dateLabel(audit.updatedAt))
                .font(.caption).monospacedDigit().foregroundStyle(.secondary)
            TimelineView(.periodic(from: .now, by: 60)) { context in
                if context.date.timeIntervalSince(audit.updatedAt) > 36 * 3600 {
                    Text(tr(.old)).font(.caption).foregroundStyle(.secondary)
                }
            }
            if let sha = audit.sha {
                Text(verbatim: sha).font(.caption.monospaced()).foregroundStyle(.secondary)
            }
            if let url = audit.link {
                Link(tr(.viewReport), destination: url)
                    .accessibilityHint(tr(.branch) + ": " + audit.branch)
            }
        }.padding(.vertical, 4)
    }

    private func dateLabel(_ value: Date) -> String {
        value.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, locale: language.locale))
    }

    private func status(_ state: GuardianAudit.State) -> String {
        switch state {
        case .passed: return "checkmark.circle"
        case .failed: return "exclamationmark.circle"
        case .running: return "clock"
        case .cancelled: return "xmark.circle"
        case .skipped: return "minus.circle"
        case .unknown: return "questionmark.circle"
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
