import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeReleaseQualityTests: XCTestCase {
    func testAllSupportedLocalesHaveReleaseCopy() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeReleaseQualityCopy.isComplete(locale), locale)
        }
    }

    func testCrashSummaryCountsOnlyReceivedCrashReports() throws {
        let date = Date(timeIntervalSince1970: 100)
        let summary = try XCTUnwrap(NativeCrashSummary.make(counts: [0, 2, 1], receivedAt: date))
        XCTAssertEqual(summary.crashReportCount, 3)
        XCTAssertEqual(summary.receivedAt, date)
        XCTAssertEqual(NativeCrashSummary.decode(try JSONEncoder().encode(summary)), summary)
        XCTAssertNil(NativeCrashSummary.make(counts: [], receivedAt: date))
        XCTAssertNil(NativeCrashSummary.make(counts: [0], receivedAt: date))
        XCTAssertNil(NativeCrashSummary.make(counts: [-1], receivedAt: date))
        XCTAssertNil(NativeCrashSummary.make(counts: [Int.max, 1], receivedAt: date))
        XCTAssertNil(NativeCrashSummary.decode(Data("invalid".utf8)))
        XCTAssertNil(NativeCrashSummary.decode(try JSONEncoder().encode(
            NativeCrashSummary(crashReportCount: -1, receivedAt: date))))
    }

    func testPublishedLegalLinksAndExplicitOverrides() {
        XCTAssertEqual(NativeCommerceLinks.publishedURL("VEKAIDPrivacyPolicyURL", info: [:])?.absoluteString,
                       "https://vekaid-t-engine.github.io/vekaid-app/vekaid-help/privacy/index.html")
        XCTAssertEqual(NativeCommerceLinks.publishedURL("VEKAIDSupportURL", info: [:])?.absoluteString,
                       "https://vekaid-t-engine.github.io/vekaid-app/vekaid-help/support/index.html")
        XCTAssertNil(NativeCommerceLinks.publishedURL("VEKAIDSupportURL", info: ["VEKAIDSupportURL": "http://example.org"]))
        XCTAssertNil(NativeCommerceLinks.publishedURL("unknown", info: [:]))
        XCTAssertEqual(NativeCommerceLinks.publishedURL("VEKAIDSupportURL", info: ["VEKAIDSupportURL": "https://example.org/help"])?.absoluteString,
                       "https://example.org/help")
    }

    @MainActor
    func testFreeReleaseNeverAllowsSandboxProductionOrUnknownPurchases() {
        let environments: [NativeSubscriptionStore.Environment?] = [nil, .sandbox, .production]
        for environment in environments {
            XCTAssertFalse(NativeSubscriptionStore.purchasesAllowed(in: environment))
        }
        XCTAssertFalse(NativeSubscriptionStore.purchasesAllowed(in: .production, testingStoreKit: true))
        XCTAssertFalse(NativeSubscriptionStore.purchasesAllowed(in: .sandbox, testingStoreKit: true))
        #if DEBUG && targetEnvironment(simulator)
        XCTAssertTrue(NativeSubscriptionStore.purchasesAllowed(in: .xcode))
        XCTAssertTrue(NativeSubscriptionStore.purchasesAllowed(in: nil, testingStoreKit: true))
        #else
        XCTAssertFalse(NativeSubscriptionStore.purchasesAllowed(in: .xcode))
        XCTAssertFalse(NativeSubscriptionStore.purchasesAllowed(in: nil, testingStoreKit: true))
        #endif
    }
}
