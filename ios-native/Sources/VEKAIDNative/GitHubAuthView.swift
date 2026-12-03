import Foundation
import SwiftUI

private final class GitHubAuthTransport: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }

    struct Result {
        let status: Int
        let retryAfter: Int?
        let data: Data
    }

    func send(_ request: URLRequest) async throws -> Result {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.httpShouldSetCookies = false
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 15
        let session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        do {
            let (bytes, response) = try await session.bytes(for: request)
            guard response.url == request.url, let http = response as? HTTPURLResponse,
                  !(300...399).contains(http.statusCode) else { throw GitHubAuthError.invalidResponse }
            let retry = http.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init).flatMap {
                (1...3_600).contains($0) ? $0 : nil
            }
            if [429, 502, 503, 504].contains(http.statusCode) {
                return Result(status: http.statusCode, retryAfter: retry, data: Data())
            }
            if http.statusCode == 401 {
                return Result(status: http.statusCode, retryAfter: nil, data: Data())
            }
            guard http.mimeType == "application/json" || http.mimeType == "application/vnd.github+json",
                  response.expectedContentLength <= GitHubAuthProtocol.maxBytes
            else { throw GitHubAuthError.invalidResponse }
            var data = Data()
            for try await byte in bytes {
                guard data.count < GitHubAuthProtocol.maxBytes else { throw GitHubAuthError.invalidResponse }
                data.append(byte)
            }
            return Result(status: http.statusCode, retryAfter: retry, data: data)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as GitHubAuthError {
            throw error
        } catch {
            if Task.isCancelled { throw CancellationError() }
            throw GitHubAuthError.network
        }
    }
}

@MainActor
struct GitHubAuthView: View {
    private enum Phase {
        case idle, requesting, challenge(GitHubAuthChallenge), checking
        case confirmed(GitHubAuthIdentity, Date), error(GitHubAuthError)
    }

    @State private var phase: Phase = .idle
    @State private var request: Task<Void, Never>?
    @State private var flowID = UUID()
    @Environment(\.openURL) private var openURL

    private var configuration: GitHubAuthConfiguration? {
        .init(Bundle.main.object(forInfoDictionaryKey: GitHubAuthConfiguration.infoKey) as? String)
    }

    var body: some View {
        List {
            Section("Compte GitHub") {
                if let config = configuration {
                    Text("VEKAID vérifie uniquement ton identité publique. Aucun accès aux dépôts privés, au courriel ou au droit de modification n’est demandé.")
                        .foregroundStyle(.secondary)
                    actions(config)
                } else {
                    Label("Connexion GitHub indisponible sur cette version.", systemImage: "info.circle")
                    Text("Aucun client GitHub valide n’est configuré dans l’application. Aucun compte n’est connecté.")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("GitHub")
        .onDisappear(perform: cancel)
    }

    @ViewBuilder private func actions(_ config: GitHubAuthConfiguration) -> some View {
        switch phase {
        case .idle:
            Button("Commencer la connexion GitHub") { start(config) }
            Button("Vérifier une session locale existante") { restore(config) }
            Button("Supprimer la session locale", role: .destructive) { disconnect(config) }
        case .requesting, .checking:
            ProgressView("Vérification en cours…")
            Button("Annuler", role: .cancel, action: cancel)
        case .challenge(let challenge):
            Text("Sur github.com, saisis ce code. Ne le partage pas et n’utilise aucun code reçu d’un tiers.")
            Text(verbatim: challenge.user_code).font(.title2.monospaced().weight(.semibold))
                .textSelection(.enabled).privacySensitive().environment(\.layoutDirection, .leftToRight)
            Button("Ouvrir github.com pour autoriser") { openURL(GitHubAuthProtocol.verificationURL) }
            Button("Annuler", role: .cancel, action: cancel)
        case .confirmed(let identity, let expiration):
            TimelineView(.periodic(from: .now, by: 60)) { context in
                if expiration > context.date {
                    Label("Identité GitHub vérifiée", systemImage: "checkmark.shield")
                    Text(verbatim: "@" + identity.login)
                } else {
                    Text("La session locale a expiré.")
                }
            }
            Button("Supprimer la session locale", role: .destructive) { disconnect(config) }
            Link("Gérer les autorisations OAuth sur GitHub",
                 destination: URL(string: "https://github.com/settings/applications")!)
        case .error(let error):
            Text(Self.message(error))
            Button("Retour") { cancel() }
            if error == .unexpectedPermissions || error == .unauthorized {
                Link("Vérifier les autorisations dans GitHub",
                     destination: URL(string: "https://github.com/settings/applications")!)
            }
        }
    }

    private func start(_ config: GitHubAuthConfiguration) {
        cancel()
        let marker = flowID
        phase = .requesting
        request = Task {
            do {
                let transport = GitHubAuthTransport()
                let result = try await transport.send(GitHubAuthProtocol.challengeRequest(config))
                guard result.status == 200 else { throw GitHubAuthError.unavailable }
                let challenge = try GitHubAuthProtocol.parseChallenge(result.data)
                let clock = ContinuousClock()
                let deadline = clock.now.advanced(by: .seconds(challenge.expires_in))
                try current(marker)
                phase = .challenge(challenge)
                var schedule = GitHubAuthSchedule(minimum: challenge.interval)
                while true {
                    let next = clock.now.advanced(by: .seconds(schedule.seconds))
                    guard next < deadline else {
                        try await clock.sleep(until: deadline)
                        throw GitHubAuthError.expired
                    }
                    try await clock.sleep(until: next)
                    try current(marker)
                    guard clock.now < deadline else { throw GitHubAuthError.expired }
                    let polled: GitHubAuthTransport.Result
                    do {
                        polled = try await transport.send(GitHubAuthProtocol.pollRequest(config, challenge))
                    } catch GitHubAuthError.network {
                        schedule.backOff()
                        continue
                    }
                    try current(marker)
                    guard clock.now < deadline else { throw GitHubAuthError.expired }
                    if [429, 502, 503, 504].contains(polled.status) {
                        schedule.backOff(retryAfter: polled.retryAfter)
                        continue
                    }
                    guard polled.status == 200 || polled.status == 400 else { throw GitHubAuthError.invalidResponse }
                    switch try GitHubAuthProtocol.parsePoll(polled.data, now: Date()) {
                    case .pending: continue
                    case .slowdown: schedule.slowDown()
                    case .credential(let credential):
                        phase = .checking
                        let identity = try await verify(credential, transport)
                        try current(marker)
                        try GitHubAuthKeychain(clientID: config.clientID).store(credential)
                        phase = .confirmed(identity, credential.expiresAt)
                        request = nil
                        return
                    }
                }
            } catch { failure(error, marker: marker) }
        }
    }

    private func restore(_ config: GitHubAuthConfiguration) {
        cancel()
        let marker = flowID
        phase = .checking
        request = Task {
            let keychain = GitHubAuthKeychain(clientID: config.clientID)
            do {
                guard let credential = try keychain.read() else { throw GitHubAuthError.unauthorized }
                guard credential.valid(at: Date()) else {
                    try keychain.clear()
                    throw GitHubAuthError.expired
                }
                let identity = try await verify(credential, GitHubAuthTransport())
                try current(marker)
                phase = .confirmed(identity, credential.expiresAt)
                request = nil
            } catch {
                if flowID == marker, error as? GitHubAuthError == .unauthorized {
                    do { try keychain.clear() } catch { failure(error, marker: marker); return }
                }
                failure(error, marker: marker)
            }
        }
    }

    private func verify(_ credential: GitHubAuthCredential, _ transport: GitHubAuthTransport) async throws -> GitHubAuthIdentity {
        let response = try await transport.send(GitHubAuthProtocol.identityRequest(credential))
        if response.status == 401 { throw GitHubAuthError.unauthorized }
        guard response.status == 200 else { throw GitHubAuthError.unavailable }
        return try GitHubAuthProtocol.parseIdentity(response.data)
    }

    private func current(_ marker: UUID) throws {
        try Task.checkCancellation()
        guard flowID == marker else { throw CancellationError() }
    }

    private func cancel() {
        request?.cancel()
        request = nil
        flowID = UUID()
        phase = .idle
    }

    private func disconnect(_ config: GitHubAuthConfiguration) {
        cancel()
        do { try GitHubAuthKeychain(clientID: config.clientID).clear() }
        catch { phase = .error(.protectedStorage) }
    }

    private func failure(_ error: Error, marker: UUID) {
        guard flowID == marker else { return }
        request = nil
        if error is CancellationError { phase = .idle }
        else { phase = .error(error as? GitHubAuthError ?? .unavailable) }
    }

    private static func message(_ error: GitHubAuthError) -> LocalizedStringKey {
        switch error {
        case .unexpectedPermissions: return "GitHub a renvoyé des permissions supplémentaires. Le jeton a été refusé."
        case .unauthorized: return "Aucune session locale valide. Tu peux te reconnecter."
        case .refused: return "Autorisation refusée sur GitHub."
        case .expired: return "La demande ou la session a expiré. Tu peux recommencer."
        case .protectedStorage: return "Le trousseau n’a pas pu être utilisé. Aucune connexion n’est confirmée."
        case .invalidConfiguration: return "Le flux appareil n’est pas disponible pour ce client GitHub."
        case .unavailable, .network: return "GitHub est indisponible pour le moment. Aucun compte n’a été vérifié."
        case .invalidResponse: return "Réponse GitHub inattendue. Aucun compte n’a été vérifié."
        }
    }
}
