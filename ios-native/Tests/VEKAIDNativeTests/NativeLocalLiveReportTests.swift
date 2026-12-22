import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeLocalLiveReportTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_796_371_200)
    let fixture = Data("""
    {"format":"vekaid.live.v1","observed_at":"2026-12-03T16:00:00.1234567+00:00",
    "providers":[{"id":"claude","state":"process-present","used_percent":null,"reset_at":null},
                 {"id":"chatgpt-images","state":"unknown","reset_at":"invalid"}],
    "hardware":{"cpu_percent":27,"ram_percent":1000,"gpu_temperature_c":52,
    "vram_used_mib":1024,"vram_total_mib":4096,"storage_free_bytes":100,"storage_total_bytes":400,
    "arbitrary_metric":315},"credential":"do-not-keep"}
    """.utf8)

    func testWindowsExporterTimestampAndSixKnownMetricsOnly() throws {
        let report = try NativeLocalLiveReport.decode(fixture, now: now)
        XCTAssertEqual(report.hardware, ["cpu_percent":27, "gpu_temperature_c":52, "vram_percent":25, "storage_percent":75])
        XCTAssertEqual(report.providers.map(\.state), [.present, .unknown])
        XCTAssertNil(report.providers.last?.reset_at)
        let sanitized = String(decoding: try JSONEncoder().encode(report), as: UTF8.self)
        XCTAssertFalse(sanitized.contains("credential"))
        XCTAssertFalse(sanitized.contains("arbitrary_metric"))
        let observed = try XCTUnwrap(report.observedAt)
        XCTAssertFalse(report.isStale(at: observed.addingTimeInterval(119.99)))
        XCTAssertTrue(report.isStale(at: observed.addingTimeInterval(120)))
    }

    func testRejectsWrongFormatDuplicateProviderAndImpossibleQuota() throws {
        let input = String(decoding: fixture, as: UTF8.self)
        for (original, bad) in [("vekaid.live.v1","not-live"), ("chatgpt-images","claude"), ("\"used_percent\":null","\"used_percent\":110")] {
            let broken = Data(input.replacingOccurrences(of: original, with: bad).utf8)
            XCTAssertThrowsError(try NativeLocalLiveReport.decode(broken, now: now))
        }
        let observed = try XCTUnwrap(NativeLocalLiveReport.parseDate("2026-12-03T16:00:00.1234567+00:00"))
        XCTAssertThrowsError(try NativeLocalLiveReport.decode(fixture, now: observed.addingTimeInterval(-61)))
    }

    func testPrivateCopyRejectsOlderObservationAndClearsOnlyItself() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let original = folder.appendingPathComponent("windows-source.json")
        let path = folder.appendingPathComponent("retained.json")
        try fixture.write(to: original)
        let storage = NativeLocalLiveReportStore(path: path)
        XCTAssertNil(try storage.load(now: now))
        let report = try NativeLocalLiveReport.decode(NativeLocalLiveReportStore.readBounded(original), now: now)
        XCTAssertEqual(try storage.apply(report, now: now), report)
        XCTAssertEqual(try storage.load(now: now), report)
        let olderData = Data(String(decoding: fixture, as: UTF8.self)
            .replacingOccurrences(of: "16:00:00", with: "15:00:00").utf8)
        let older = try NativeLocalLiveReport.decode(olderData, now: now)
        XCTAssertThrowsError(try storage.apply(older, now: now))
        XCTAssertEqual(try storage.load(now: now), report)
        try storage.clear()
        XCTAssertNil(try storage.load(now: now))
        XCTAssertEqual(try Data(contentsOf: original), fixture)
    }

    func testFileReadIsBoundedAndDisallowsSymlinks() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let path = folder.appendingPathComponent("report.json")
        try Data(repeating: 0, count: NativeLocalLiveReport.maxBytes + 1).write(to: path)
        XCTAssertThrowsError(try NativeLocalLiveReportStore.readBounded(path))
        try fixture.write(to: path)
        let link = folder.appendingPathComponent("link.json")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: path)
        XCTAssertThrowsError(try NativeLocalLiveReportStore.readBounded(link))
    }
}

extension NativeLocalLiveReportTests {
    func testOfflineReportCopyCoversAllLocalesAndDisclosesLocalScope() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeOfflineReportCopy.isComplete(locale), locale)
            XCTAssertTrue(NativeLiveCopy.hasCompleteCopy(locale), locale)
            for key in NativeOfflineReportCopy.Key.allCases {
                let copy = NativeOfflineReportCopy.text(key, locale)
                XCTAssertFalse(copy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if locale != "en" {
                    XCTAssertNotEqual(copy, NativeOfflineReportCopy.text(key, "en"), locale)
                }
            }
        }
        let disclosure = NativeOfflineReportCopy.text(.intro, "zh-Hans")
        XCTAssertTrue(disclosure.contains("仅保存在这部 iPhone"))
        XCTAssertTrue(disclosure.contains("不会连接电脑"))
    }
}
