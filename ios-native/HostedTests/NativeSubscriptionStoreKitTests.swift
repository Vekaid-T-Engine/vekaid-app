#if os(iOS)
import StoreKit
import StoreKitTest
import XCTest
@testable import VEKAIDNative

/// StoreKit 2 end to end against the local test configuration (StoreKit/VEKAIDStoreKitTest.storekit):
/// load both plans, buy, see the entitlement, lose it when the transaction is gone. No App Store
/// account, no real transaction, nothing charged.
final class NativeSubscriptionStoreKitTests: XCTestCase {
    @MainActor
    func testLocalConfigurationLoadsBothPlansAndAPurchaseUnlocksPremium() async throws {
        let session = try SKTestSession(configurationFileNamed: "VEKAIDStoreKitTest")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        defer { session.clearTransactions() }

        let store = NativeSubscriptionStore(testingStoreKit: true)
        await store.load()
        XCTAssertEqual(store.state, .loaded)
        XCTAssertEqual(store.products.map(\.id), NativeSubscriptionCatalog.identifiers)
        XCTAssertFalse(store.isPremium)
        let yearly = try XCTUnwrap(store.product(NativeSubscriptionCatalog.yearly))
        XCTAssertEqual(yearly.subscription?.subscriptionPeriod.unit, .year)
        XCTAssertEqual(store.yearlySavingsPercent, 33, "Computed from the two configured test prices")

        let monthly = try XCTUnwrap(store.product(NativeSubscriptionCatalog.monthly))
        await store.purchase(monthly)
        XCTAssertEqual(store.notice, .purchased)
        XCTAssertEqual(store.activeProductID, NativeSubscriptionCatalog.monthly)
        XCTAssertTrue(store.isPremium)

        session.clearTransactions()
        // The local StoreKit daemon can still expose the previous entitlement just
        // after clearTransactions (50109195582). Observe revocation with a hard bound.
        let deadline = ProcessInfo.processInfo.systemUptime + 10
        repeat {
            await store.refreshEntitlements()
            if !store.isPremium { break }
            try await Task.sleep(nanoseconds: 200_000_000)
        } while ProcessInfo.processInfo.systemUptime < deadline
        XCTAssertFalse(store.isPremium, "No transaction, no Premium")
    }
}
#endif
