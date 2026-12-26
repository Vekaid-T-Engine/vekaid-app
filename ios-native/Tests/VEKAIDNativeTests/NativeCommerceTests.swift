import AuthenticationServices
import XCTest
@testable import VEKAIDNative

final class NativeCommerceTests: XCTestCase {
    private func isolatedDefaults() -> UserDefaults {
        let name = "vekaid.commerce.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    // MARK: Copy

    func testEveryShellLanguageHasCompleteCommercialCopy() {
        XCTAssertEqual(Set(NativeCommerceCopy.locales), Set(NativeShellLocale.supported))
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeCommerceCopy.isComplete(code), code)
            for key in [NativeCommerceCopy.Key.passwordRule, .errorWeakPassword] {
                let rule = NativeCommerceCopy.text(key, code)
                XCTAssertTrue(rule.contains("15") && rule.contains("4096"), code)
            }
            XCTAssertTrue(NativeCommerceCopy.text(.savings, code).contains("{n}"), code)
            if code != "en" {
                XCTAssertNotEqual(NativeCommerceCopy.text(.signInTitle, code), NativeCommerceCopy.text(.signInTitle, "en"), code)
                XCTAssertNotEqual(NativeCommerceCopy.text(.offersUnavailable, code), NativeCommerceCopy.text(.offersUnavailable, "en"), code)
            }
        }
        XCTAssertEqual(NativeCommerceCopy.savings(33, "fr"), "Économie de 33\u{00A0}%")
        for code in NativeShellLocale.supported {
            XCTAssertFalse(NativeCommerceCopy.savings(33, code).contains(" %"), "\(code): the sign must not wrap alone")
        }
        XCTAssertEqual(NativeCommerceCopy.text(.signInTitle, "zh-Hans"), "登录 VEKAID")
        XCTAssertEqual(NativeCommerceCopy.text(.signInTitle, "sv"), NativeCommerceCopy.text(.signInTitle, "en"))
    }

    // MARK: Google OAuth (PKCE)

    func testPKCEMatchesTheRFC7636Example() {
        XCTAssertEqual(NativeGoogleOAuth.challenge(for: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"),
                       "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        let verifier = NativeGoogleOAuth.makeVerifier()
        XCTAssertEqual(verifier.count, 43)
        XCTAssertNotEqual(verifier, NativeGoogleOAuth.makeVerifier())
        XCTAssertFalse(verifier.contains("=") || verifier.contains("+") || verifier.contains("/"))
    }

    func testGoogleClientIDRedirectAndAuthorizationRequestAreStrict() throws {
        for bad in ["", "abc", "123.apps.example.com", "x y.apps.googleusercontent.com", ".apps.googleusercontent.com"] {
            XCTAssertThrowsError(try NativeGoogleOAuth(clientID: bad), bad)
        }
        let google = try NativeGoogleOAuth(clientID: "123-abc.apps.googleusercontent.com")
        XCTAssertEqual(google.redirectScheme, "com.googleusercontent.apps.123-abc")
        XCTAssertEqual(google.redirectURI, "com.googleusercontent.apps.123-abc:/oauthredirect")
        let url = google.authorizationURL(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk", state: "s1")
        let items = Dictionary(uniqueKeysWithValues: URLComponents(url: url, resolvingAgainstBaseURL: false)!
            .queryItems!.map { ($0.name, $0.value ?? "") })
        XCTAssertEqual(url.host, "accounts.google.com")
        XCTAssertEqual(items["scope"], "openid", "Only the stable subject: no e-mail, no profile")
        XCTAssertEqual(items["code_challenge_method"], "S256")
        XCTAssertEqual(items["code_challenge"], "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
        XCTAssertEqual(items["state"], "s1")
        XCTAssertEqual(items["response_type"], "code")

        let body = String(data: google.tokenRequest(code: "c+1", verifier: "v").httpBody!, encoding: .utf8)!
        XCTAssertTrue(body.contains("code=c%2B1"))
        XCTAssertTrue(body.contains("code_verifier=v"))
        XCTAssertFalse(body.contains("client_secret"), "Installed apps never hold a secret")
    }

    func testGoogleCallbackNeedsTheSameStateAndACode() throws {
        let google = try NativeGoogleOAuth(clientID: "123-abc.apps.googleusercontent.com")
        let base = "com.googleusercontent.apps.123-abc:/oauthredirect"
        for bad in [base + "?state=s1&state=x&code=c", base + "?state=s1&code=c&code=d",
                    base + "?state=s1&code=c#fragment", google.redirectScheme + "://other/oauthredirect?state=s1&code=c",
                    google.redirectScheme + ":/wrong?state=s1&code=c"] {
            XCTAssertThrowsError(try google.code(from: URL(string: bad)!, expectedState: "s1"))
        }
        XCTAssertEqual(try google.code(from: URL(string: base + "?state=s1&code=xyz")!, expectedState: "s1"), "xyz")
        XCTAssertThrowsError(try google.code(from: URL(string: base + "?state=other&error=access_denied")!, expectedState: "s1")) {
            XCTAssertEqual($0 as? NativeGoogleOAuth.Failure, .stateMismatch)
        }
        XCTAssertThrowsError(try google.code(from: URL(string: base + "?state=other&code=xyz")!, expectedState: "s1")) {
            XCTAssertEqual($0 as? NativeGoogleOAuth.Failure, .stateMismatch)
        }
        XCTAssertThrowsError(try google.code(from: URL(string: base + "?error=access_denied&state=s1")!, expectedState: "s1")) {
            XCTAssertEqual($0 as? NativeGoogleOAuth.Failure, .denied)
        }
        XCTAssertThrowsError(try google.code(from: URL(string: "evil:/oauthredirect?state=s1&code=xyz")!, expectedState: "s1"))
        XCTAssertEqual(try NativeGoogleOAuth.subject(from: Data(#"{"sub":"10769150350006150715113082367"}"#.utf8)),
                       "10769150350006150715113082367")
        XCTAssertThrowsError(try NativeGoogleOAuth.subject(from: Data(#"{"email":"a@b.c"}"#.utf8)))
        XCTAssertThrowsError(try NativeGoogleOAuth.accessToken(from: Data("{}".utf8)))
    }

    // MARK: Accounts on this device

    func testSignInCreatesOneAccountPerProviderSubjectAndCopiesGuestDataWithoutMovingIt() throws {
        let defaults = isolatedDefaults()
        defaults.set(Data("guest missions".utf8), forKey: "vekaid.native.missions.v1")
        let first = try NativeAccountRegistry.signIn(provider: .apple, subject: "001.apple", attachGuestData: true, defaults: defaults)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .account(first.id))
        XCTAssertEqual(first.links.map(\.provider), [.apple])
        XCTAssertEqual(defaults.data(forKey: NativeAccounts.Space.account(first.id).key("vekaid.native.missions.v1")),
                       Data("guest missions".utf8))
        XCTAssertEqual(defaults.data(forKey: "vekaid.native.missions.v1"), Data("guest missions".utf8), "Guest data stays")

        let again = try NativeAccountRegistry.signIn(provider: .apple, subject: "001.apple", attachGuestData: true, defaults: defaults)
        XCTAssertEqual(again.id, first.id)
        let other = try NativeAccountRegistry.signIn(provider: .google, subject: "g-42", attachGuestData: false, defaults: defaults)
        XCTAssertNotEqual(other.id, first.id)
        XCTAssertNil(defaults.data(forKey: NativeAccounts.Space.account(other.id).key("vekaid.native.missions.v1")),
                     "Without consent nothing is copied")
        XCTAssertEqual(NativeAccountRegistry.accounts(defaults).count, 2)
        XCTAssertThrowsError(try NativeAccountRegistry.signIn(provider: .apple, subject: "  ", attachGuestData: false, defaults: defaults))

        NativeAccountRegistry.signOut(defaults)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest)
        XCTAssertNil(NativeAccountRegistry.active(defaults))
    }

    func testDeletingAnAccountRemovesItsSpaceOnlyAndClosesIt() throws {
        let defaults = isolatedDefaults()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        defaults.set(Data("guest".utf8), forKey: "vekaid.native.missions.v1")
        let kept = try NativeAccountRegistry.signIn(provider: .google, subject: "keep", attachGuestData: true, defaults: defaults)
        let gone = try NativeAccountRegistry.signIn(provider: .apple, subject: "gone", attachGuestData: true, defaults: defaults)
        let goneFolder = NativeAccounts.Space.account(gone.id).directory(root.appendingPathComponent("Academy", isDirectory: true))
        let keptFolder = NativeAccounts.Space.account(kept.id).directory(root.appendingPathComponent("Academy", isDirectory: true))
        let guestFolder = root.appendingPathComponent("Academy", isDirectory: true)
        for folder in [goneFolder, keptFolder] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data("progress".utf8).write(to: folder.appendingPathComponent("progress.json"))
        }
        try Data("guest progress".utf8).write(to: guestFolder.appendingPathComponent("progress.json"))

        try NativeAccountRegistry.delete(gone.id, defaults: defaults, supportRoot: root)

        XCTAssertFalse(FileManager.default.fileExists(atPath: goneFolder.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: keptFolder.appendingPathComponent("progress.json").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: guestFolder.appendingPathComponent("progress.json").path))
        XCTAssertNil(defaults.data(forKey: NativeAccounts.Space.account(gone.id).key("vekaid.native.missions.v1")))
        XCTAssertNotNil(defaults.data(forKey: NativeAccounts.Space.account(kept.id).key("vekaid.native.missions.v1")))
        XCTAssertEqual(defaults.data(forKey: "vekaid.native.missions.v1"), Data("guest".utf8))
        XCTAssertEqual(NativeAccountRegistry.accounts(defaults).map(\.id), [kept.id])
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest, "Deleting the open account closes it")
    }

    func testSignInPresentationKeepsAppleFirstAndUnavailableProvidersOut() {
        let all: [NativeAccounts.Provider] = [.github, .email, .google, .apple]
        XCTAssertEqual(NativeAccounts.signInPresentationOrder(all), [.apple, .google, .email, .github])
        XCTAssertEqual(NativeAccounts.signInPresentationOrder([.github, .email]), [.email, .github])
        XCTAssertEqual(NativeAccounts.signInPresentationOrder([.google]), [.google])
        XCTAssertTrue(NativeAccounts.signInPresentationOrder([]).isEmpty)
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeProviderPrivacyCopy.hasCopy(locale), locale)
        }
    }

    func testAppleRequiresAnExplicitEnabledFlagRatherThanAString() {
        for value in ["false", "true", "YES", "anything"] {
            XCTAssertFalse(NativeAccounts.availableProviders(["VEKAIDSignInWithAppleEnabled": value]).contains(.apple))
        }
        XCTAssertFalse(NativeAccounts.availableProviders(["VEKAIDSignInWithAppleEnabled": false]).contains(.apple))
        XCTAssertTrue(NativeAccounts.availableProviders(["VEKAIDSignInWithAppleEnabled": true]).contains(.apple))
    }

    func testThisBuildOffersNoProviderItCannotUse() {
        XCTAssertTrue(NativeAccounts.availableProviders([:]).isEmpty)
        XCTAssertEqual(NativeAccounts.availableProviders(["CFBundleURLTypes": [["CFBundleURLSchemes": ["com.googleusercontent.apps.1-a"]]],
                                                          "VEKAIDGoogleClientID": "1-a.apps.googleusercontent.com",
                                                          "VEKAIDSignInWithAppleEnabled": true]), [.google, .apple])
    }

    // MARK: Subscriptions

    func testYearlySavingIsComputedFromStoreKitPricesNeverFixed() {
        XCTAssertEqual(NativeSubscriptionCatalog.yearlySavingsPercent(monthly: Decimal(string: "4.99")!, yearly: Decimal(string: "39.99")!), 33)
        XCTAssertNil(NativeSubscriptionCatalog.yearlySavingsPercent(monthly: 5, yearly: 60))
        XCTAssertNil(NativeSubscriptionCatalog.yearlySavingsPercent(monthly: 5, yearly: 70))
        XCTAssertNil(NativeSubscriptionCatalog.yearlySavingsPercent(monthly: 0, yearly: 10))
        XCTAssertEqual(NativeSubscriptionCatalog.ordered(["x", NativeSubscriptionCatalog.yearly, NativeSubscriptionCatalog.monthly]) { $0 },
                       [NativeSubscriptionCatalog.monthly, NativeSubscriptionCatalog.yearly])
    }

    func testPublicLinksAreHTTPSConfigurationOnly() {
        XCTAssertNil(NativeCommerceLinks.url("VEKAIDSupportURL", info: [:]))
        XCTAssertNil(NativeCommerceLinks.url("VEKAIDSupportURL", info: ["VEKAIDSupportURL": "http://example.com"]))
        XCTAssertEqual(NativeCommerceLinks.url("VEKAIDSupportURL", info: ["VEKAIDSupportURL": "https://example.com/help"])?.host,
                       "example.com")
    }

    // MARK: Export and revocation

    func testExportHoldsOnlyTheActiveSpaceAndNeverTokens() throws {
        let defaults = isolatedDefaults()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        defaults.set(Data("guest missions".utf8), forKey: "vekaid.native.missions.v1")
        let guestFolder = root.appendingPathComponent("VEKAIDAcademy", isDirectory: true)
        try FileManager.default.createDirectory(at: guestFolder, withIntermediateDirectories: true)
        try Data("guest progress".utf8).write(to: guestFolder.appendingPathComponent("progress.json"))

        let guest = try NativeAccountExport.archive(defaults: defaults, supportRoot: root)
        XCTAssertEqual(guest.space, "guest")
        XCTAssertEqual(guest.values["vekaid.native.missions.v1"], Data("guest missions".utf8))
        XCTAssertEqual(guest.files["VEKAIDAcademy/progress.json"], Data("guest progress".utf8))

        let account = try NativeAccountRegistry.signIn(provider: .google, subject: "g-1", attachGuestData: false, defaults: defaults)
        let accountFolder = NativeAccounts.Space.account(account.id).directory(guestFolder)
        try FileManager.default.createDirectory(at: accountFolder, withIntermediateDirectories: true)
        try Data("account progress".utf8).write(to: accountFolder.appendingPathComponent("progress.json"))
        defaults.set(Data("account missions".utf8), forKey: NativeAccounts.Space.account(account.id).key("vekaid.native.missions.v1"))

        let mine = try NativeAccountExport.archive(defaults: defaults, supportRoot: root)
        XCTAssertEqual(mine.space, account.id.uuidString.lowercased(), "A VEKAID identifier, never the provider subject")
        XCTAssertEqual(mine.values["vekaid.native.missions.v1"], Data("account missions".utf8))
        XCTAssertEqual(mine.files, ["VEKAIDAcademy/progress.json": Data("account progress".utf8)])

        NativeAccountRegistry.signOut(defaults)
        let back = try NativeAccountExport.archive(defaults: defaults, supportRoot: root)
        XCTAssertEqual(Set(back.files.keys), ["VEKAIDAcademy/progress.json"], "The guest export never includes accounts/")
        XCTAssertEqual(back.files["VEKAIDAcademy/progress.json"], Data("guest progress".utf8))

        let url = try NativeAccountExport.write(back, directory: root)
        let text = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(text.contains(NativeAccountExport.format))
        XCTAssertFalse(text.contains("g-1"), "No provider subject in the export")
        XCTAssertFalse(text.lowercased().contains("token"))
    }

    func testRevokedOrUnknownAppleCredentialClosesTheAccount() {
        XCTAssertTrue(NativeAccountMaintenance.closesAccount(.revoked))
        XCTAssertTrue(NativeAccountMaintenance.closesAccount(.notFound))
        XCTAssertFalse(NativeAccountMaintenance.closesAccount(.authorized))
        XCTAssertFalse(NativeAccountMaintenance.closesAccount(.transferred))
    }
}
