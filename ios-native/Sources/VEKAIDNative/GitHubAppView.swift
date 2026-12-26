import SwiftUI

/// "My GitHub repositories": the repositories each user selected for VEKAID's read-only GitHub
/// App, their open pull requests and issues, and missions drafted from them.
/// Shown only when the app's public client ID and slug are configured in the build: without
/// them there is no entry point at all, never a button that cannot work.
@MainActor
struct GitHubAppView: View {
    let language: NativeShellLocale
    let config: GitHubApp.Configuration
    /// Adds a mission to Work; returns false when local storage refused it.
    let addMission: (Mission) -> Bool

    private enum Phase: Equatable {
        case checking, signedOut, requesting, challenge(code: String), loading, paused
        case ready([GitHubApp.Repository]), failed(String)
    }

    @State private var phase: Phase = .checking
    @State private var task: Task<Void, Never>?
    @Environment(\.openURL) private var openURL

    private func t(_ key: GitHubAppCopy.Key) -> String { GitHubAppCopy.text(key, language.identifier) }
    private var keychain: GitHubAppKeychain { GitHubAppKeychain(clientID: config.clientID) }

    var body: some View {
        VEKAIDSignatureList {
            Section {
                Text(t(.intro)).foregroundStyle(.secondary)
                    .accessibilityIdentifier("github-app-intro")
            }
            Section { content }
            if case .ready = phase {
                Section {
                    Link(t(.manage), destination: GitHubApp.installationsURL)
                    Button(t(.disconnect), role: .destructive, action: signOut)
                        .accessibilityIdentifier("github-app-sign-out")
                    Link(t(.revoke), destination: GitHubApp.authorizationsURL)
                }
            }
        }
        .navigationTitle(t(.title))
        .task { if phase == .checking { resume() } }
        .onDisappear {
            switch phase {
            case .checking, .loading, .requesting, .challenge: cancelLoading()
            default: break
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .checking, .loading, .requesting:
            ProgressView()
            Button(t(.cancel), role: .cancel, action: cancelLoading)
                .accessibilityIdentifier("github-app-cancel-loading")
        case .paused:
            if (try? keychain.read()) != nil {
                Button(t(.refresh)) { load() }
                    .accessibilityIdentifier("github-app-retry-loading")
            }
            Button(t(.connect)) { connect() }
        case .signedOut:
            Button(t(.connect)) { connect() }
                .accessibilityIdentifier("github-app-connect")
        case .challenge(let code):
            Text(t(.code))
            Text(verbatim: code).font(.title2.monospaced().weight(.semibold))
                .textSelection(.enabled).environment(\.layoutDirection, .leftToRight)
            Button(t(.openGitHub)) { openURL(GitHubAuthProtocol.verificationURL) }
            Text(t(.waiting)).foregroundStyle(.secondary)
            Button(t(.cancel), role: .cancel, action: cancelLoading)
        case .ready(let repositories):
            if repositories.isEmpty {
                Text(t(.noRepos)).foregroundStyle(.secondary)
                Link(t(.choose), destination: config.installURL)
                    .accessibilityIdentifier("github-app-choose")
            } else {
                ForEach(repositories) { repository in
                    NavigationLink {
                        GitHubAppRepositoryView(language: language, config: config, repository: repository,
                                                addMission: addMission)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: repository.fullName).font(.headline)
                                .environment(\.layoutDirection, .leftToRight)
                            Text([repository.isPrivate ? t(.privateLabel) : t(.publicLabel), repository.language]
                                .compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Link(t(.choose), destination: config.installURL)
            }
            Button(t(.refresh)) { load() }
        case .failed(let message):
            Text(message)
            if (try? keychain.read()) != nil {
                Button(t(.refresh)) { load() }
                    .accessibilityIdentifier("github-app-retry-loading")
            }
            Button(t(.connect)) { connect() }
        }
    }

    // MARK: Flows

    private func resume() {
        do {
            guard try keychain.read() != nil else { phase = .signedOut; return }
            load()
        } catch { phase = .failed(t(.errExpired)) }
    }

    /// A valid credential, refreshed first when the 8-hour token has expired.
    private func credential(_ transport: GitHubAuthTransport,
                            timeout: TimeInterval) async throws -> GitHubApp.Credential {
        guard let stored = try keychain.read() else { throw GitHubApp.Failure.expired }
        if stored.valid(at: Date()) { return stored }
        let response = try await transport.send(try GitHubApp.refreshRequest(config, stored, now: Date()),
                                                maxBytes: GitHubApp.maxBytes, resourceTimeout: timeout)
        try Task.checkCancellation()
        // A temporary network error is not proof of an expired credential.
        if response.status != 200 && response.status != 400 && response.status != 401 {
            throw GitHubAuthError.network
        }
        guard response.status == 200, case .credential(let fresh) = try GitHubApp.parseToken(response.data, now: Date())
        else { throw GitHubApp.Failure.expired }
        try keychain.store(fresh)
        return fresh
    }

    private func connect() {
        task?.cancel()
        phase = .requesting
        task = Task {
            do {
                let transport = GitHubAuthTransport()
                let first = try await transport.send(GitHubApp.challengeRequest(config))
                try Task.checkCancellation()
                guard first.status == 200 else { throw GitHubApp.Failure.invalidResponse }
                let challenge = try GitHubAuthProtocol.parseChallenge(first.data)
                phase = .challenge(code: challenge.user_code)
                let clock = ContinuousClock()
                let deadline = clock.now.advanced(by: .seconds(challenge.expires_in))
                var schedule = GitHubAuthSchedule(minimum: challenge.interval)
                while clock.now < deadline {
                    try await clock.sleep(until: min(deadline, clock.now.advanced(by: .seconds(schedule.seconds))))
                    try Task.checkCancellation()
                    guard clock.now < deadline else { break }
                    let polled = try await transport.send(GitHubApp.pollRequest(config, deviceCode: challenge.device_code))
                    try Task.checkCancellation()
                    if [429, 502, 503, 504].contains(polled.status) { schedule.backOff(retryAfter: polled.retryAfter); continue }
                    guard polled.status == 200 || polled.status == 400 else { throw GitHubApp.Failure.invalidResponse }
                    switch try GitHubApp.parseToken(polled.data, now: Date()) {
                    case .pending: continue
                    case .slowdown: schedule.slowDown()
                    case .credential(let credential):
                        try keychain.store(credential)
                        load()
                        return
                    }
                }
                throw GitHubApp.Failure.expired
            } catch is CancellationError {
            } catch { if !Task.isCancelled { fail(error) } }
        }
    }

    private func cancelLoading() {
        task?.cancel()
        task = nil
        phase = .paused
    }

    private func load() {
        task?.cancel()
        phase = .loading
        task = Task {
            do {
                let transport = GitHubAuthTransport()
                let clock = ContinuousClock()
                let deadline = clock.now.advanced(by: GitHubApp.discoveryBudget)
                func remainingTimeout() throws -> TimeInterval {
                    try Task.checkCancellation()
                    return try GitHubApp.requestTimeout(remaining: clock.now.duration(to: deadline))
                }
                let token = try await credential(transport, timeout: remainingTimeout())
                let installs = try await transport.send(try GitHubApp.installationsRequest(token, now: Date()),
                                                        maxBytes: GitHubApp.maxBytes,
                                                        resourceTimeout: remainingTimeout())
                try check(installs.status)
                var repositories: [GitHubApp.Repository] = []
                for installation in try GitHubApp.parseInstallations(installs.data, config: config) {
                    for page in 1...5 {
                        let response = try await transport.send(
                            try GitHubApp.repositoriesRequest(token, installation: installation.id, page: page, now: Date()),
                            maxBytes: GitHubApp.maxBytes, resourceTimeout: remainingTimeout())
                        try Task.checkCancellation()
                        try check(response.status)
                        let batch = try GitHubApp.parseRepositories(response.data)
                        repositories += batch.filter { candidate in !repositories.contains { $0.id == candidate.id } }
                        if batch.count < GitHubApp.pageSize { break }
                    }
                }
                try Task.checkCancellation()
                _ = try remainingTimeout()
                phase = .ready(repositories.sorted { $0.fullName.lowercased() < $1.fullName.lowercased() })
            } catch is CancellationError {
            } catch { if !Task.isCancelled { fail(error) } }
        }
    }

    private func check(_ status: Int) throws {
        if status == 401 { throw GitHubApp.Failure.unauthorized }
        guard status == 200 else { throw GitHubAuthError.unavailable }
    }

    private func fail(_ error: Error) {
        switch error as? GitHubApp.Failure {
        case .writePermission?, .foreignInstallation?:
            phase = .failed(t(.errPermission))
        case .expired?, .unauthorized?:
            try? keychain.clear()
            phase = .failed(t(.errExpired))
        default:
            phase = .failed(t(.errNetwork))
        }
    }

    private func signOut() {
        task?.cancel()
        task = nil
        do { try keychain.clear(); phase = .signedOut } catch { phase = .failed(t(.errNetwork)) }
    }
}

/// Open pull requests and issues of one selected repository, read-only, with missions drafted
/// from them on request.
@MainActor
struct GitHubAppRepositoryView: View {
    let language: NativeShellLocale
    let config: GitHubApp.Configuration
    let repository: GitHubApp.Repository
    let addMission: (Mission) -> Bool

    @State private var pulls: [GitHubApp.Item]?
    @State private var issues: [GitHubApp.Item]?
    @State private var failed = false
    @State private var retryID = 0
    @State private var created: Set<Int> = []

    private func t(_ key: GitHubAppCopy.Key) -> String { GitHubAppCopy.text(key, language.identifier) }

    var body: some View {
        VEKAIDSignatureList {
            if let description = repository.description, !description.isEmpty {
                Section { Text(verbatim: description).foregroundStyle(.secondary) }
            }
            section(t(.pulls), pulls)
            section(t(.issues), issues)
            if failed {
                Section {
                    Text(t(.errNetwork))
                    Button(t(.refresh)) { retryID += 1 }
                        .accessibilityIdentifier("github-app-retry-items")
                }
            }
            Section { Link("GitHub", destination: repository.url) }
        }
        .navigationTitle(Text(verbatim: repository.fullName))
        .task(id: retryID) { await load() }
    }

    @ViewBuilder private func section(_ title: String, _ items: [GitHubApp.Item]?) -> some View {
        VEKAIDSection(title) {
            if let items {
                if items.isEmpty { Text(t(.none)).foregroundStyle(.secondary) }
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        Link(destination: item.url) {
                            Text(verbatim: "#\(item.number) " + item.title).font(.subheadline.weight(.semibold))
                        }
                        Text(verbatim: "@" + item.author + " · " + item.updatedAt).font(.caption).foregroundStyle(.secondary)
                        if created.contains(item.id) {
                            Label(t(.created), systemImage: "checkmark.circle").font(.caption)
                        } else {
                            Button(t(.toMission)) {
                                if addMission(GitHubApp.mission(from: item, repository: repository)) { created.insert(item.id) }
                            }
                            .font(.caption.weight(.semibold))
                            .accessibilityIdentifier("github-app-mission-\(item.number)")
                        }
                    }
                }
            } else if !failed {
                ProgressView()
            }
        }
    }

    private func load() async {
        failed = false
        let keychain = GitHubAppKeychain(clientID: config.clientID)
        do {
            guard let token = try keychain.read(), token.valid(at: Date()) else { throw GitHubApp.Failure.expired }
            let response = try await GitHubAuthTransport().send(
                try GitHubApp.itemsRequest(repository: repository, credential: token, now: Date()), maxBytes: GitHubApp.maxBytes)
            guard response.status == 200 else { throw GitHubAuthError.unavailable }
            let items = try GitHubApp.parseItems(response.data, repository: repository)
            try Task.checkCancellation()
            pulls = items.filter { $0.kind == .pullRequest }
            issues = items.filter { $0.kind == .issue }
        } catch { if !Task.isCancelled { failed = true } }
    }
}
