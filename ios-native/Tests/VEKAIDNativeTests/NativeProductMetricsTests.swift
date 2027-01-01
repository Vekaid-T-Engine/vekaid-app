import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeProductMetricsTests: XCTestCase {
    func testOptInCountsAndDeletion() throws {
        let suite = "VEKAID.metrics.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let metrics = NativeProductMetrics(defaults: defaults)
        XCTAssertFalse(metrics.enabled)
        metrics.record(.missionCreated)
        XCTAssertNil(defaults.object(forKey: NativeProductMetrics.countsKey))
        XCTAssertNil(metrics.report)
        metrics.setEnabled(true)
        metrics.record(.missionCreated)
        metrics.record(.missionCreated)
        metrics.record(.academySessionStarted)
        XCTAssertEqual(metrics.counts[.missionCreated], 2)
        XCTAssertEqual(metrics.counts[.academySessionStarted], 1)
        XCTAssertTrue(try XCTUnwrap(metrics.report).contains("mission_created,2"))
        metrics.clear()
        XCTAssertTrue(metrics.enabled)
        XCTAssertNil(metrics.report)
        metrics.record(.briefingRefreshRequested)
        metrics.setEnabled(false)
        XCTAssertNil(defaults.object(forKey: NativeProductMetrics.countsKey))
        XCTAssertNil(metrics.report)
        metrics.record(.missionCreated)
        metrics.setEnabled(true)
        XCTAssertNil(metrics.report)
    }

    func testBoundedAllowlist() throws {
        let suite = "VEKAID.metrics.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let metrics = NativeProductMetrics(defaults: defaults)
        metrics.setEnabled(true)
        defaults.set(["mission_created": Int.max, "academy_session_first_answer_saved": -3, "unknown": 123],
                     forKey: NativeProductMetrics.countsKey)
        metrics.record(.missionCreated)
        XCTAssertEqual(metrics.counts[.missionCreated], NativeProductMetrics.maximum)
        XCTAssertEqual(metrics.counts[.academySessionStarted], 0)
        XCTAssertFalse(try XCTUnwrap(metrics.report).contains("unknown"))
        XCTAssertEqual(metrics.counts.count, NativeProductEvent.allCases.count)
    }

    func testCopyAndEvents() {
        for locale in NativeShellLocale.supported {
            for key in NativeProductMetricsCopy.Key.allCases {
                XCTAssertFalse(NativeProductMetricsCopy.text(key, locale).isEmpty)
            }
            for event in NativeProductEvent.allCases {
                XCTAssertFalse(NativeProductMetricsCopy.label(event, locale).isEmpty)
            }
        }
    }
}
