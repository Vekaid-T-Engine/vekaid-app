import Foundation

/// VEKAID accounts, prepared per the owner's decisions of 7 December 2026 (see
/// ACCOUNTS-ARCHITECTURE-DECISION.md and firebase/FIREBASE-STUDY.md). Not wired to the live
/// storage yet: today every screen still reads the guest space, exactly as before.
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
        case google, apple, github

        /// Info.plist keys that a build must carry before the provider may be offered at all.
        /// Apple also needs the Sign in with Apple entitlement, which needs the paid Apple
        /// Developer Program: until then the key is absent and no Apple button exists.
        var configurationKey: String {
            switch self {
            case .google: "VEKAIDGoogleClientID"
            case .apple: "VEKAIDSignInWithAppleEnabled"
            case .github: "VEKAIDGitHubAppClientID"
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
    }

    enum Failure: Error, Equatable { case alreadyLinked, lastLink, targetNotEmpty, verificationFailed }

    /// Providers this build can really offer: only those whose configuration is present.
    static func availableProviders(_ info: [String: Any]) -> [Provider] {
        Provider.allCases.filter { provider in
            switch info[provider.configurationKey] {
            case let flag as Bool: flag
            case let value as String: !value.isEmpty
            default: false
            }
        }
    }

    /// The `UserDefaults` keys that belong to a person (preferences of the device stay global).
    static let personalKeys = ["vekaid.native.missions.v1", "vekaid.native.missions.backup.v1",
                               "vekaid.native.local-profile.v1", NativeLearnerProfile.storageKey]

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
