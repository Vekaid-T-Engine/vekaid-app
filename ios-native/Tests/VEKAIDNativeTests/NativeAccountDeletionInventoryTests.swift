import XCTest
@testable import VEKAIDNative

final class NativeAccountDeletionInventoryTests: XCTestCase {
    func testInvalidSupportRootPreservesAccountPreferences() throws {
        let suite = "VEKAID-inventory-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let account = try NativeAccountRegistry.signIn(provider: .email, subject: "test-user",
                                                      attachGuestData: false, defaults: defaults)
        let key = NativeAccounts.Space.account(account.id).key("draft")
        defaults.set("kept", forKey: key)
        let invalid = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data([1]).write(to: invalid, options: .withoutOverwriting)
        defer { try? FileManager.default.removeItem(at: invalid) }

        XCTAssertThrowsError(try NativeAccountRegistry.delete(account.id, defaults: defaults, supportRoot: invalid))
        XCTAssertEqual(defaults.string(forKey: key), "kept")
        XCTAssertTrue(NativeAccountRegistry.accounts(defaults).contains { $0.id == account.id })
    }
}
