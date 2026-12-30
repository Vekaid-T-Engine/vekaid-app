import Foundation

/// VEKAID accounts, prepared per the owner's decisions of 7 December 2026 (see
/// ACCOUNTS-ARCHITECTURE-DECISION.md and firebase/FIREBASE-STUDY.md). The personal data
/// (missions, local profile, learner profile) is read and written in the active space. No
/// sign-in exists yet, so the active space is the guest space and the keys are today's keys.
///
/// - An account is a VEKAID identifier, independent of GitHub, Google or Apple; providers are
///   revocable links to it.
/// - Guest mode stays, and keeps the current storage keys untouched: no existing data moves.
/// - Each account has its own key namespace; signing out returns to the guest space and shows
///   nothing of the account.
/// - First sign-in copies the guest data into the account, verifies every copied value, and
///   never deletes or overwrites anything.
enum NativeAccounts {
    enum Provider: String, CaseIterable, Codable, Sendable {
        case google, apple, github, email

        /// Info.plist keys that a build must carry before the provider may be offered at all.
        /// Apple also needs the Sign in with Apple entitlement, which needs the paid Apple
        /// Developer Program: until then the key is absent and no Apple button exists.
        var configurationKey: String {
            switch self {
            case .google: "VEKAIDGoogleClientID"
            case .apple: "VEKAIDSignInWithAppleEnabled"
            case .github: "VEKAIDGitHubOAuthClientID"
            case .email: NativeEmailAuth.infoKey
            }
        }
    }

    struct ProviderLink: Codable, Equatable, Sendable {
        let provider: Provider
        /// The provider's stable subject (never an e-mail address, never a token).
        let subject: String
        let linkedAt: Date
    }

    struct Account: Codable, Equatable, Sendable {
        let id: UUID
        var links: [ProviderLink]
        let createdAt: Date

        mutating func link(_ new: ProviderLink) throws {
            guard !links.contains(where: { $0.provider == new.provider }) else { throw Failure.alreadyLinked }
            links.append(new)
        }

        /// The last link cannot be removed: the account would become unreachable.
        mutating func unlink(_ provider: Provider) throws {
            guard links.count > 1 else { throw Failure.lastLink }
            links.removeAll { $0.provider == provider }
        }
    }

    enum Space: Equatable, Sendable {
        case guest
        case account(UUID)

        /// Guest keeps today's keys byte for byte; an account prefixes them.
        func key(_ base: String) -> String {
            switch self {
            case .guest: base
            case .account(let id): "vekaid.account." + id.uuidString.lowercased() + "." + base
            }
        }

        /// Files: guest keeps today's folder; an account gets its own sub-folder of it.
        func directory(_ base: URL) -> URL {
            switch self {
            case .guest: base
            case .account(let id): base.appendingPathComponent("accounts", isDirectory: true)
                .appendingPathComponent(id.uuidString.lowercased(), isDirectory: true)
            }
        }

        /// Keychain items (kSecAttrAccount): guest keeps today's value; an account prefixes it.
        func keychainAccount(_ base: String) -> String {
            switch self {
            case .guest: base
            case .account(let id): id.uuidString.lowercased() + "." + base
            }
        }
    }

    enum Failure: Error, Equatable { case alreadyLinked, lastLink, targetNotEmpty, verificationFailed }

    /// Presentation order is separate from availability and persisted provider identifiers.
    /// This keeps the private/native route first, then Google, email and GitHub.
    static func signInPresentationOrder(_ available: [Provider]) -> [Provider] {
        [Provider.apple, .google, .email, .github].filter { available.contains($0) }
    }

    /// Providers this build can really offer: only those whose configuration is present.
    static func availableProviders(_ info: [String: Any]) -> [Provider] {
        Provider.allCases.filter { provider in
            if provider == .email { return NativeEmailAuth(info: info) != nil }
            // An arbitrary string such as "false" must not activate Apple's native button.
            if provider == .apple { return (info[provider.configurationKey] as? Bool) == true }
            if provider == .google {
                guard let raw = info[provider.configurationKey] as? String,
                      let google = try? NativeGoogleOAuth(clientID: raw),
                      let types = info["CFBundleURLTypes"] as? [[String: Any]] else { return false }
                return types.contains { ($0["CFBundleURLSchemes"] as? [String])?.contains(google.redirectScheme) == true }
            }
            return switch info[provider.configurationKey] {
            case let flag as Bool: flag
            case let value as String: !value.isEmpty
            default: false
            }
        }
    }

    /// Device key naming the space the app reads and writes: an account id, or absent for guest.
    /// Set by the future sign-in flow, and today by tests only. Choosing a space is not
    /// authentication: it separates people's data on one device, it does not protect it.
    static let activeSpaceKey = "vekaid.native.activeSpace.v1"

    /// The Application Support sub-folder of the active space: today's folder for the guest,
    /// `<name>/accounts/<id>/` for an account. Every personal file store goes through it.
    static func personalFolder(_ name: String, defaults: UserDefaults = .standard) throws -> URL {
        activeSpace(defaults).directory(
            try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
                .appendingPathComponent(name, isDirectory: true))
    }

    /// The active space; anything that is not a valid account id is the guest space.
    static func activeSpace(_ defaults: UserDefaults = .standard) -> Space {
        guard let raw = defaults.string(forKey: activeSpaceKey), let id = UUID(uuidString: raw) else { return .guest }
        return .account(id)
    }

    /// The key under which a personal value is stored in the active space.
    static func storageKey(_ base: String, defaults: UserDefaults = .standard) -> String {
        activeSpace(defaults).key(base)
    }

    /// Everything that belongs to a person follows the active space:
    /// - these `UserDefaults` keys;
    /// - files: Academy progress (`AcademyProgress.url`), legacy workshop (`NativeLegacyWorkshopStore`);
    /// - keychain: GitHub identity, GitHub App, Live device pairing.
    /// Device settings stay global: language, accessibility, reduced motion,
    /// internal-space setting, and the public briefing cache.
    /// The `UserDefaults` keys that belong to a person:
    static let careerGoalKey = "vekaid.native.careerGoal.v1"
    static let personalPlanGoalKey = "vekaid.native.personalPlan.goal.v1"
    static let personalPlanDomainKey = "vekaid.native.personalPlan.domain.v1"
    static let personalPlanMinutesKey = "vekaid.native.personalPlan.minutes.v1"
    static let personalKeys = ["vekaid.native.missions.v1", "vekaid.native.missions.backup.v1",
                               "vekaid.native.local-profile.v1", NativeLearnerProfile.storageKey, careerGoalKey, personalPlanGoalKey, personalPlanDomainKey, personalPlanMinutesKey, NativePersonalSetup.levelKey, NativePersonalSetup.interestKey, NativePersonalSetup.goalKey, NativePersonalSetup.avatarKey, NativeOnboarding.completedKey, "vekaid.native.interviewDraft.v1", "vekaid.native.briefing.readHistory.v1", "vekaid.native.studio.shortDraft.v1", "vekaid.native.studio.suggestion.v1", "vekaid.native.studio.storyRecovery.v1", "vekaid.native.studio.voiceDraft.v1", StudioNarrationSettings.key, "vekaid.native.releaseReview.v1", "vekaid.native.workspaceLinks.v1", "vekaid.native.searchHistoryEnabled.v1", "vekaid.native.searchHistory.v1", "vekaid.native.evidenceReview.v1"]

    struct CopyReport: Equatable { let copied: [String]; let skippedEmpty: [String] }

    /// Copies the guest data into an account space, then reads every value back and compares it.
    /// Refuses when the account space already holds any of these keys (never overwrites), and
    /// never removes the guest data: the user confirms before anything is cleaned up.
    static func copyGuest(into account: UUID, defaults: UserDefaults, keys: [String] = personalKeys) throws -> CopyReport {
        let target = Space.account(account)
        guard keys.allSatisfy({ defaults.object(forKey: target.key($0)) == nil }) else { throw Failure.targetNotEmpty }
        var copied: [String] = [], skipped: [String] = []
        for key in keys {
            guard let value = defaults.object(forKey: key) else { skipped.append(key); continue }
            defaults.set(value, forKey: target.key(key))
            copied.append(key)
        }
        for key in copied {
            guard let source = defaults.object(forKey: key) as? NSObject,
                  let copy = defaults.object(forKey: target.key(key)) as? NSObject, source.isEqual(copy) else {
                copied.forEach { defaults.removeObject(forKey: target.key($0)) }   // undo the partial copy only
                throw Failure.verificationFailed
            }
        }
        return CopyReport(copied: copied, skippedEmpty: skipped)
    }
}
