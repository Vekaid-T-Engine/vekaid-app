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

    func send(_ request: URLRequest, maxBytes: Int = GitHubAuthProtocol.maxBytes) async throws -> Result {
        guard (1...GitHubAuthorizedRepositories.maxBytes).contains(maxBytes) else { throw GitHubAuthError.invalidResponse }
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
                  response.expectedContentLength <= maxBytes
            else { throw GitHubAuthError.invalidResponse }
            var data = Data()
            for try await byte in bytes {
                guard data.count < maxBytes else { throw GitHubAuthError.invalidResponse }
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
        case idle, signedOut, requesting, challenge(GitHubAuthChallenge), checking
        case confirmed(GitHubAuthIdentity, Date), error(GitHubAuthError)
    }

    @State private var phase: Phase = .idle
    @State private var request: Task<Void, Never>?
    @State private var flowID = UUID()
    @State private var repositories: [GitHubAuthorizedRepositories.Repository]?
    @State private var repositoryPage = 0
    @State private var nextPage = false
    @State private var fetchingRepositories = false
    @State private var repositoryError = false
    let language: NativeShellLocale

    private func copy(_ key: GitHubAuthCopy.Key) -> String {
        GitHubAuthCopy.text(key, language.identifier)
    }

    private func tr(_ fr: String, _ en: String) -> String {
        language.identifier == "fr" ? fr : en
    }

    @Environment(\.openURL) private var openURL

    private var configuration: GitHubAuthConfiguration? {
        .init(Bundle.main.object(forInfoDictionaryKey: GitHubAuthConfiguration.infoKey) as? String)
    }

    var body: some View {
        List {
            Section(copy(.account)) {
                if let config = configuration {
                    Text(copy(.scope))
                        .foregroundStyle(.secondary)
                    actions(config)
                } else {
                    Label(copy(.unavailable), systemImage: "info.circle")
                        .accessibilityIdentifier("github-auth-no-config")
                    Text(copy(.unconfigured))
                        .foregroundStyle(.secondary)
                }
            }
            if configuration != nil {
                Section {
                    Text(copy(.localOnly)).foregroundStyle(.secondary)
                    Link(copy(.revoke), destination: GitHubAuthProtocol.authorizationsURL)
                }
            }
            if let config = configuration, case .confirmed(let identity, let expiration) = phase {
                TimelineView(.periodic(from: .now, by: 15)) { context in
                    if expiration > context.date {
                        repositoryRows(config, identity: identity)
                    }
                }
            }
        }
        .navigationTitle("GitHub")
        .onDisappear(perform: cancel)
    }

    @ViewBuilder private func actions(_ config: GitHubAuthConfiguration) -> some View {
        switch phase {
        case .idle, .signedOut:
            if case .signedOut = phase {
                Label(copy(.disconnected), systemImage: "checkmark.circle")
            }
            Button(copy(.connect)) { start(config) }
            Button(copy(.checkSession)) { restore(config) }
            Button(copy(.disconnect), role: .destructive) { disconnect(config) }
        case .requesting, .checking:
            ProgressView(tr("Vérification en cours…", "Verifying…"))
            Button(tr("Annuler", "Cancel"), role: .cancel, action: cancel)
        case .challenge(let challenge):
            Text(tr("Sur github.com, saisis ce code. Ne le partage pas et n’utilise aucun code reçu d’un tiers.", "Enter this code on github.com. Do not share it or enter a code sent by anyone else."))
            Text(verbatim: challenge.user_code).font(.title2.monospaced().weight(.semibold))
                .textSelection(.enabled).privacySensitive().environment(\.layoutDirection, .leftToRight)
            Button(tr("Ouvrir github.com pour autoriser", "Open github.com to authorize")) { openURL(GitHubAuthProtocol.verificationURL) }
            Button(tr("Annuler", "Cancel"), role: .cancel, action: cancel)
        case .confirmed(let identity, let expiration):
            TimelineView(.periodic(from: .now, by: 60)) { context in
                if expiration > context.date {
                    Label(tr("Identité GitHub vérifiée", "GitHub identity verified"), systemImage: "checkmark.shield")
                    Text(verbatim: "@" + identity.login)
                } else {
                    Text(tr("La session locale a expiré.", "The local session has expired."))
                }
            }
            Button(copy(.disconnect), role: .destructive) { disconnect(config) }
        case .error(let error):
            Text(message(error))
            Button(tr("Retour", "Back")) { cancel() }
            if error == .unexpectedPermissions || error == .unauthorized {
                Link(tr("Vérifier les autorisations dans GitHub", "Review authorizations on GitHub"),
                     destination: GitHubAuthProtocol.authorizationsURL)
            }
        }
    }

    private func repositoryRows(_ config: GitHubAuthConfiguration, identity: GitHubAuthIdentity) -> some View {
        Section(tr("Mes dépôts publics", "My public repositories")) {
            Button(tr("Afficher mes dépôts publics", "Load my public repositories")) {
                fetchRepositories(config, identity: identity, page: 1)
            }
            .disabled(fetchingRepositories)
            .accessibilityIdentifier("github-auth-public-repos")
            if fetchingRepositories { ProgressView() }
            if repositoryError {
                Text(tr("Impossible de lire les dépôts pour le moment.", "Could not load repositories right now."))
                    .foregroundStyle(.secondary)
            }
            if let repositories {
                if repositories.isEmpty {
                    Text(tr("Aucun dépôt public détenu par ce compte.", "No public repositories owned by this account."))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(repositories) { repo in
                        Link(destination: repo.url) { Label(repo.name, systemImage: "arrow.up.right.square") }
                    }
                    if nextPage {
                        Button(tr("Afficher la suite", "Load more")) {
                            fetchRepositories(config, identity: identity, page: repositoryPage + 1)
                        }.disabled(fetchingRepositories)
                    } else if repositoryPage == GitHubAuthorizedRepositories.pageLimit {
                        Text(tr("Affichage limité aux dépôts publics récents.", "Showing recent public repositories only."))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func fetchRepositories(_ config: GitHubAuthConfiguration, identity: GitHubAuthIdentity, page: Int) {
        guard request == nil else { return }
        let marker = flowID
        let keychain = GitHubAuthKeychain(clientID: config.clientID)
        fetchingRepositories = true
        repositoryError = false
        request = Task {
            defer {
                if flowID == marker {
                    request = nil
                    fetchingRepositories = false
                }
            }
            do {
                guard let credential = try keychain.read() else { throw GitHubAuthError.unauthorized }
                let read = try GitHubAuthorizedRepositories.request(credential, page: page, now: Date())
                let response = try await GitHubAuthTransport().send(read, maxBytes: GitHubAuthorizedRepositories.maxBytes)
                try current(marker)
                guard credential.valid(at: Date()) else { throw GitHubAuthError.expired }
                if response.status == 401 { throw GitHubAuthError.unauthorized }
                guard response.status == 200 else { throw GitHubAuthError.unavailable }
                let batch = try GitHubAuthorizedRepositories.read(response.data, account: identity)
                var values = page == 1 ? [] : repositories ?? []
                var seen = Set(values.map(\.id))
                values.append(contentsOf: batch.filter { seen.insert($0.id).inserted })
                repositories = values
                repositoryPage = page
                nextPage = page < GitHubAuthorizedRepositories.pageLimit && batch.count == GitHubAuthorizedRepositories.pageSize
            } catch {
                guard flowID == marker, !Task.isCancelled else { return }
                if let failure = error as? GitHubAuthError,
                   [.expired, .unauthorized, .protectedStorage].contains(failure) {
                    repositories = nil
                    do {
                        if failure != .protectedStorage { try keychain.clear() }
                        phase = .error(failure)
                    } catch { phase = .error(.protectedStorage) }
                } else {
                    repositoryError = true
                }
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
                let identity = try await verify(credential, GitHubAuthTransport())
                try current(marker)
                phase = .confirmed(identity, credential.expiresAt)
                request = nil
            } catch {
                if flowID == marker, !Task.isCancelled,
                   let reason = error as? GitHubAuthError, [.unauthorized, .expired].contains(reason) {
                    do { try keychain.clear() } catch { failure(error, marker: marker); return }
                }
                failure(error, marker: marker)
            }
        }
    }

    private func verify(_ credential: GitHubAuthCredential, _ transport: GitHubAuthTransport) async throws -> GitHubAuthIdentity {
        guard credential.valid(at: .now) else { throw GitHubAuthError.expired }
        let response = try await transport.send(GitHubAuthProtocol.identityRequest(credential))
        try Task.checkCancellation()
        return try GitHubAuthProtocol.verifiedIdentity(status: response.status, data: response.data,
                                                       credential: credential, now: .now)
    }

    private func current(_ marker: UUID) throws {
        try Task.checkCancellation()
        guard flowID == marker else { throw CancellationError() }
    }

    private func cancel() {
        request?.cancel()
        request = nil
        flowID = UUID()
        repositories = nil
        repositoryPage = 0
        nextPage = false
        fetchingRepositories = false
        repositoryError = false
        phase = .idle
    }

    private func disconnect(_ config: GitHubAuthConfiguration) {
        cancel()
        do {
            try GitHubAuthKeychain(clientID: config.clientID).clear()
            phase = .signedOut
        } catch { phase = .error(.protectedStorage) }
    }

    private func failure(_ error: Error, marker: UUID) {
        guard flowID == marker else { return }
        request = nil
        if error is CancellationError { phase = .idle }
        else { phase = .error(error as? GitHubAuthError ?? .unavailable) }
    }

    private func message(_ error: GitHubAuthError) -> String {
        switch error {
        case .unexpectedPermissions: return tr("GitHub a renvoyé des permissions supplémentaires. Le jeton a été refusé.", "GitHub returned extra permissions. The credential was rejected.")
        case .unauthorized: return tr("Aucune session locale valide. Tu peux te reconnecter.", "No valid local session. You can connect again.")
        case .refused: return tr("Autorisation refusée sur GitHub.", "Authorization was denied on GitHub.")
        case .expired: return tr("La demande ou la session a expiré. Tu peux recommencer.", "The request or session has expired. You can try again.")
        case .protectedStorage: return tr("Le trousseau n’a pas pu être utilisé. Aucune connexion n’est confirmée.", "The Keychain could not be used. No connection has been confirmed.")
        case .invalidConfiguration: return tr("Le flux appareil n’est pas disponible pour ce client GitHub.", "Device sign-in is unavailable for this GitHub client.")
        case .unavailable, .network: return tr("GitHub est indisponible pour le moment. Aucun compte n’a été vérifié.", "GitHub is temporarily unavailable. No account has been verified.")
        case .invalidResponse: return tr("Réponse GitHub inattendue. Aucun compte n’a été vérifié.", "Unexpected GitHub response. No account has been verified.")
        }
    }
}
