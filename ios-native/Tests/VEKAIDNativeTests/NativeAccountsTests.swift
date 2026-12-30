import XCTest
@testable import VEKAIDNative

final class NativeAccountsTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "NativeAccountsTests"
    private let ada = UUID(), bob = UUID()

    override func setUp() {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }
    override func tearDown() { defaults.removePersistentDomain(forName: suite) }

    func testGuestKeepsTodaysKeysSoNoExistingDataMoves() {
        for key in NativeAccounts.personalKeys { XCTAssertEqual(NativeAccounts.Space.guest.key(key), key) }
    }

    func testAccountsHaveSeparateNamespaces() {
        let key = "vekaid.native.missions.v1"
        let a = NativeAccounts.Space.account(ada).key(key), b = NativeAccounts.Space.account(bob).key(key)
        XCTAssertNotEqual(a, b)
        XCTAssertNotEqual(a, key)
        defaults.set(Data("ada".utf8), forKey: a)
        XCTAssertNil(defaults.object(forKey: b), "one account never reads another's data")
        XCTAssertNil(defaults.object(forKey: key), "nor the guest's")
    }

    func testActiveSpaceIsGuestUnlessAValidAccountIdIsStored() {
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest, "no sign-in: guest")
        defaults.set("not-an-id", forKey: NativeAccounts.activeSpaceKey)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .guest, "an invalid value never opens an account")
        defaults.set(ada.uuidString, forKey: NativeAccounts.activeSpaceKey)
        XCTAssertEqual(NativeAccounts.activeSpace(defaults), .account(ada))
    }

    func testStorageFollowsTheActiveSpace() {
        let key = NativeLearnerProfile.storageKey
        XCTAssertEqual(NativeAccounts.storageKey(key, defaults: defaults), key, "guest: today's key, byte for byte")
        defaults.set(ada.uuidString, forKey: NativeAccounts.activeSpaceKey)
        let adaKey = NativeAccounts.storageKey(key, defaults: defaults)
        defaults.set(bob.uuidString, forKey: NativeAccounts.activeSpaceKey)
        let bobKey = NativeAccounts.storageKey(key, defaults: defaults)
        XCTAssertEqual(adaKey, NativeAccounts.Space.account(ada).key(key))
        XCTAssertNotEqual(adaKey, bobKey)
        XCTAssertNotEqual(adaKey, key)
    }

    func testFilesAndKeychainFollowTheSpaceAndGuestKeepsTodaysPlaces() throws {
        let base = URL(fileURLWithPath: "/tmp/VEKAID-Local", isDirectory: true)
        XCTAssertEqual(NativeAccounts.Space.guest.directory(base), base, "guest: today's folder")
        let a = NativeAccounts.Space.account(ada).directory(base), b = NativeAccounts.Space.account(bob).directory(base)
        XCTAssertNotEqual(a, b)
        XCTAssertEqual(a.deletingLastPathComponent().lastPathComponent, "accounts")
        XCTAssertTrue(a.path.hasPrefix(base.path + "/"), "an account folder stays inside the app's folder")
        XCTAssertEqual(NativeAccounts.Space.guest.keychainAccount("device"), "device", "guest: today's keychain item")
        XCTAssertNotEqual(NativeAccounts.Space.account(ada).keychainAccount("device"),
                          NativeAccounts.Space.account(bob).keychainAccount("device"))

        XCTAssertEqual(try NativeAccounts.personalFolder("VEKAID-Local", defaults: defaults).lastPathComponent, "VEKAID-Local")
        defaults.set(ada.uuidString, forKey: NativeAccounts.activeSpaceKey)
        let adaFolder = try NativeAccounts.personalFolder("VEKAID-Local", defaults: defaults)
        XCTAssertEqual(adaFolder.lastPathComponent, ada.uuidString.lowercased())
    }

    func testCopyGuestCopiesVerifiesAndKeepsTheOriginal() throws {
        let missions = Data(#"[{"title":"AZ-900"}]"#.utf8)
        defaults.set(missions, forKey: "vekaid.native.missions.v1")
        let report = try NativeAccounts.copyGuest(into: ada, defaults: defaults)
        XCTAssertEqual(report.copied, ["vekaid.native.missions.v1"])
        XCTAssertEqual(report.skippedEmpty, NativeAccounts.personalKeys.filter { $0 != "vekaid.native.missions.v1" })
        XCTAssertEqual(defaults.data(forKey: NativeAccounts.Space.account(ada).key("vekaid.native.missions.v1")), missions)
        XCTAssertEqual(defaults.data(forKey: "vekaid.native.missions.v1"), missions, "the guest data is never deleted")
    }

    func testCopyGuestCarriesTheLearnerProfile() throws {
        defaults.set("developer", forKey: NativeLearnerProfile.storageKey)
        let report = try NativeAccounts.copyGuest(into: ada, defaults: defaults)
        XCTAssertEqual(report.copied, [NativeLearnerProfile.storageKey])
        XCTAssertEqual(defaults.string(forKey: NativeAccounts.Space.account(ada).key(NativeLearnerProfile.storageKey)), "developer")
        XCTAssertEqual(defaults.string(forKey: NativeLearnerProfile.storageKey), "developer", "the guest data is never deleted")
    }

    func testCopyGuestNeverOverwritesAnAccount() throws {
        defaults.set(Data("guest".utf8), forKey: "vekaid.native.missions.v1")
        let existing = Data("account".utf8)
        defaults.set(existing, forKey: NativeAccounts.Space.account(ada).key("vekaid.native.local-profile.v1"))
        XCTAssertThrowsError(try NativeAccounts.copyGuest(into: ada, defaults: defaults)) {
            XCTAssertEqual($0 as? NativeAccounts.Failure, .targetNotEmpty)
        }
        XCTAssertEqual(defaults.data(forKey: NativeAccounts.Space.account(ada).key("vekaid.native.local-profile.v1")), existing)
        XCTAssertNil(defaults.object(forKey: NativeAccounts.Space.account(ada).key("vekaid.native.missions.v1")))
    }

    func testUnreadableRegistryIsNeverTreatedAsAnAbsentOrEmptyAccountList() throws {
        let corrupt = Data("not-an-account-list".utf8)
        defaults.set(corrupt, forKey: NativeAccountRegistry.storageKey)
        XCTAssertThrowsError(try NativeAccountRegistry.load(defaults)) {
            XCTAssertEqual($0 as? NativeAccountRegistry.StorageFailure, .unreadableRegistry)
        }
        XCTAssertThrowsError(try NativeAccountRegistry.signIn(provider: .email, subject: "uid", attachGuestData: false, defaults: defaults))
        XCTAssertEqual(defaults.data(forKey: NativeAccountRegistry.storageKey), corrupt, "Sign-in never overwrites unreadable accounts")
        XCTAssertThrowsError(try NativeAccountRegistry.delete(ada, defaults: defaults))
        XCTAssertEqual(defaults.data(forKey: NativeAccountRegistry.storageKey), corrupt, "Delete never wipes other accounts")
    }

    func testWrongRegistryValueTypeIsNotTreatedAsFirstLaunch() throws {
        defaults.set("unreadable-fixture", forKey: NativeAccountRegistry.storageKey)
        XCTAssertThrowsError(try NativeAccountRegistry.load(defaults))
        XCTAssertThrowsError(try NativeAccountRegistry.signIn(provider: .email, subject: "fixture", attachGuestData: false, defaults: defaults))
        XCTAssertEqual(defaults.string(forKey: NativeAccountRegistry.storageKey), "unreadable-fixture")
    }

    func testGuestAndAccountsKeepFictitiousDataIsolated() throws {
        let key = "vekaid.native.missions.v1"
        let first = try NativeAccountRegistry.signIn(provider: .apple, subject: "fixture-a", attachGuestData: true, defaults: defaults)
        let second = try NativeAccountRegistry.signIn(provider: .google, subject: "fixture-b", attachGuestData: false, defaults: defaults)
        let guest = Data("guest-fixture".utf8), a = Data("account-a-fixture".utf8), b = Data("account-b-fixture".utf8)
        defaults.set(guest, forKey: key)
        defaults.set(a, forKey: NativeAccounts.Space.account(first.id).key(key))
        defaults.set(b, forKey: NativeAccounts.Space.account(second.id).key(key))

        defaults.set(first.id.uuidString, forKey: NativeAccounts.activeSpaceKey)
        XCTAssertEqual(defaults.data(forKey: NativeAccounts.storageKey(key, defaults: defaults)), a)
        defaults.set(second.id.uuidString, forKey: NativeAccounts.activeSpaceKey)
        XCTAssertEqual(defaults.data(forKey: NativeAccounts.storageKey(key, defaults: defaults)), b)
        defaults.removeObject(forKey: NativeAccounts.activeSpaceKey)
        XCTAssertEqual(defaults.data(forKey: NativeAccounts.storageKey(key, defaults: defaults)), guest)

        let support = FileManager.default.temporaryDirectory.appendingPathComponent("vekaid-isolation-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        try NativeAccountRegistry.delete(first.id, defaults: defaults, supportRoot: support)
        XCTAssertNil(defaults.object(forKey: NativeAccounts.Space.account(first.id).key(key)))
        XCTAssertEqual(defaults.data(forKey: NativeAccounts.Space.account(second.id).key(key)), b)
        XCTAssertEqual(defaults.data(forKey: key), guest)
        XCTAssertEqual(try NativeAccountRegistry.load(defaults).map(\.id), [second.id])
    }

    func testLinksAreUniqueAndTheLastOneStays() throws {
        var account = NativeAccounts.Account(id: ada, links: [.init(provider: .google, subject: "g-1", linkedAt: .now)], createdAt: .now)
        XCTAssertThrowsError(try account.link(.init(provider: .google, subject: "g-2", linkedAt: .now)))
        try account.link(.init(provider: .github, subject: "42", linkedAt: .now))
        try account.unlink(.google)
        XCTAssertEqual(account.links.map(\.provider), [.github])
        XCTAssertThrowsError(try account.unlink(.github)) { XCTAssertEqual($0 as? NativeAccounts.Failure, .lastLink) }
    }

    func testOnlyConfiguredProvidersAreOffered() {
        XCTAssertEqual(NativeAccounts.availableProviders([:]), [], "today's build offers no sign-in provider")
        XCTAssertEqual(NativeAccounts.availableProviders(["VEKAIDSignInWithAppleEnabled": false, "VEKAIDGoogleClientID": ""]), [])
        XCTAssertEqual(NativeAccounts.availableProviders(["VEKAIDGoogleClientID": "123.apps.googleusercontent.com"]), [])
        XCTAssertEqual(NativeAccounts.availableProviders(["VEKAIDSignInWithAppleEnabled": true]), [.apple])
    }

    func testCurrentBuildDeclaresNoProvider() {
        XCTAssertEqual(NativeAccounts.availableProviders(Bundle.main.infoDictionary ?? [:]).filter { $0 != .github }, [],
                       "no Google or Apple button may exist before its infrastructure does")
    }
}
