import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
@testable import VEKAIDNative

final class NativeBriefingTests: XCTestCase {
    let now = ISO8601DateFormatter().date(from: "2026-12-03T08:00:00Z")!

    func testRealPinnedBundleAndPublishedLocales() async throws {
        let nextDay = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-29T08:00:00Z"))
        let read = await NativeBriefingRepository(cacheURL: { throw NativeBriefingFailure.cache }).offline(now: nextDay)
        let edition = try XCTUnwrap(read?.edition)
        XCTAssertEqual(read?.location, .bundle)
        XCTAssertEqual(read?.source, .live)
        XCTAssertEqual(edition.items.count, 5)
        XCTAssertFalse(edition.isCurrent(now: nextDay))
        let wholeSecond = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-28T15:18:03Z"))
        XCTAssertEqual(edition.generatedAt.timeIntervalSince(wholeSecond), 0.162, accuracy: 0.001)
        XCTAssertEqual(edition.items.filter { $0.source.hasSuffix(" · Dot") }.count, 2)
        for language in NativeBriefingEdition.localeTags {
            XCTAssertTrue(edition.items.allSatisfy {
                let content = $0.localized(language)
                return content.language == language && content.sections.count == 6
            }, language)
        }
    }

    func testForegroundRefreshRespectsCooldownAndClockChanges() {
        let last = now
        XCTAssertTrue(NativeBriefingEdition.shouldRefreshOnActivation(lastChecked: nil, now: last))
        XCTAssertFalse(NativeBriefingEdition.shouldRefreshOnActivation(lastChecked: last, now: last))
        XCTAssertFalse(NativeBriefingEdition.shouldRefreshOnActivation(lastChecked: last, now: last.addingTimeInterval(899)))
        XCTAssertTrue(NativeBriefingEdition.shouldRefreshOnActivation(lastChecked: last, now: last.addingTimeInterval(900)))
        XCTAssertTrue(NativeBriefingEdition.shouldRefreshOnActivation(lastChecked: last, now: last.addingTimeInterval(-1)))
    }

    func testFreshnessResetsAtParisMidnight() throws {
        let before = ISO8601DateFormatter().date(from: "2026-12-02T22:59:59Z")!
        let midnight = before.addingTimeInterval(1)
        let edition = try NativeBriefingEdition.decode(fixture(date: "2026-12-02T22:58:00Z"), source: .pages, now: before)
        XCTAssertTrue(edition.isCurrent(now: before))
        XCTAssertFalse(edition.isCurrent(now: midnight))
        XCTAssertEqual(NativeBriefingEdition.locale("zh_CN"), "zh-Hans")
        XCTAssertEqual(NativeBriefingEdition.locale("zh_TW"), "fr")
        XCTAssertEqual(NativeBriefingEdition.locale("ar_SA"), "ar")
    }

    func testMalformedAndOversizedMaterialCannotReplaceEdition() throws {
        for date in ["invalid", "2026-02-31T12:00:00Z", "2026-12-03T08:05:01Z"] {
            XCTAssertThrowsError(try NativeBriefingEdition.decode(fixture(date: date), source: .pages, now: now))
        }
        let oversized = Data(repeating: 0, count: NativeBriefingEdition.maxBytes + 1)
        XCTAssertThrowsError(try NativeBriefingEdition.decode(oversized, source: .pages, now: now)) {
            XCTAssertEqual($0 as? NativeBriefingFailure, .oversized)
        }
        for link in ["https://127.0.0.1/x", "https://[::1]/x", "https://admin:pwd@github.com",
                     "file:///etc/hosts", "http://github.com/x", "https://repo.local/x"] {
            XCTAssertThrowsError(try NativeBriefingEdition.decode(fixture(link: link), source: .pages, now: now), link)
        }
        let short = try fixture()
        XCTAssertThrowsError(try NativeBriefingEdition.decode(short, source: .live, now: now))
        let canonical = try NativeBriefingEdition.decode(short, source: .pages, now: now).items.first
        XCTAssertEqual(canonical?.localized("en").language, "fr", "Damaged translation must not hide valid canonical content")
    }

    func testEffectiveOriginPathsAndRateLimit() throws {
        for candidate in ["https://api.github.com:443/repos/Vekaid-T-Engine/vekaid-app/contents/daily-briefing.json?ref=briefing-live",
                          "https://www.github.com/repos/Vekaid-T-Engine/vekaid-app/contents/daily-briefing.json?ref=briefing-live",
                          "https://api.github.com/repos/Vekaid-T-Engine/vekaid-app/contents/daily-briefing.json?ref=main",
                          "https://api.github.com@untrusted.org/"] {
            XCTAssertFalse(NativeBriefingSource.live.accepts(URL(string: candidate)), candidate)
        }
        let source = NativeBriefingSource.live
        XCTAssertTrue(source.accepts(source.endpoint))
        func response(_ code: Int, _ headers: [String: String] = [:]) throws -> HTTPURLResponse {
            try XCTUnwrap(HTTPURLResponse(url: source.endpoint, statusCode: code, httpVersion: nil, headerFields: headers))
        }
        XCTAssertEqual(NativeBriefingTransport.check(try response(403, ["x-ratelimit-remaining":"0"]), source: source), .rateLimited)
        XCTAssertEqual(NativeBriefingTransport.check(try response(429), source: source), .rateLimited)
        XCTAssertEqual(NativeBriefingTransport.check(try response(302), source: source), .unexpectedHTTP)
        XCTAssertEqual(NativeBriefingTransport.check(try response(200, ["Content-Length":"2000000"]), source: source), .oversized)
        XCTAssertEqual(NativeBriefingTransport.check(try response(200), source: .pages), .deniedOrigin)
        XCTAssertNil(NativeBriefingTransport.check(try response(200), source: source))
    }

    func testNewestNetworkCacheAndFailureSurviveReopen() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = root.appendingPathComponent("last-good-v1.json")
        defer { try? FileManager.default.removeItem(at: root) }
        let first = try fixture(title: "first", date: "2026-12-02T01:00:00Z")
        let latest = try fixture(title: "latest", date: "2026-12-02T03:00:00Z")
        let early = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: {
            if $0 == .pages { return latest }
            return first
        })
        let success = try await early.refresh(now: now)
        XCTAssertEqual(success.reading?.edition.items.first?.title, "latest")
        XCTAssertEqual(success.reading?.location, .network)
        XCTAssertEqual(success.failures[.live], .malformed)
        XCTAssertFalse(success.cacheWriteFailed)
        let reopened = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: {
            if $0 == .pages { return first }
            throw NativeBriefingFailure.rateLimited
        })
        let keep = try await reopened.refresh(now: now)
        XCTAssertEqual(keep.reading?.edition.items.first?.title, "latest")
        XCTAssertEqual(keep.reading?.location, .cache)
        XCTAssertEqual(keep.failures[.live], .rateLimited)
    }

    func testStorageFailureDoesNotHideNetworkAndIsReported() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let target = root.appendingPathComponent("cannot-write-below-file")
        try Data().write(to: root)
        defer { try? FileManager.default.removeItem(at: root) }
        let actual = try fixture(title: "available", date: "2026-12-02T03:00:00Z")
        let repo = NativeBriefingRepository(bundled: { Data() }, cacheURL: { target }, fetch: {
            if $0 == .live { throw NativeBriefingFailure.connection }
            return actual
        })
        let update = try await repo.refresh(now: now)
        XCTAssertEqual(update.reading?.edition.items.first?.title, "available")
        XCTAssertEqual(update.reading?.location, .network)
        XCTAssertTrue(update.cacheWriteFailed)
        let retained = await repo.offline(now: now)
        XCTAssertEqual(retained?.location, .memory)
    }

    func testOptionalRealPublicGETWithExactEffectiveHosts() async throws {
        guard ProcessInfo.processInfo.environment["VEKAID_TEST_PUBLIC_BRIEFING"] == "1"
        else { throw XCTSkip("Set VEKAID_TEST_PUBLIC_BRIEFING=1 to allow two public GET requests.") }
        async let pages = NativeBriefingTransport.get(.pages)
        async let live = NativeBriefingTransport.get(.live)
        let (p,l) = try await (pages, live)
        let referenceNow = Date()
        XCTAssertFalse(try NativeBriefingEdition.decode(p, source: .pages, now: referenceNow).items.isEmpty)
        XCTAssertFalse(try NativeBriefingEdition.decode(l, source: .live, now: referenceNow).items.isEmpty)
    }

    func testExpandedLiveEditionKeepsBoundedValidation() throws {
        func edition(_ count: Int) throws -> Data {
            let articles: [[String: Any]] = (0..<count).map { index in
                ["title": "Synthetic test \(index)", "category": "Tests", "source": "Fixture",
                 "summary": "Test snapshot.", "date": "2026-12-02",
                 "url": "https://github.com/advisories/fixture-\(index)", "ids": ["fixture-\(index)"],
                 "sections": (0..<6).map { ["heading": "Section \($0)", "body": "Fixture only."] }]
            }
            return try JSONSerialization.data(withJSONObject: [
                "version": 1, "generatedAt": "2026-12-02T10:00:00Z", "items": articles
            ])
        }
        XCTAssertEqual(try NativeBriefingEdition.decode(edition(15), source: .live, now: now).items.count, 15)
        XCTAssertThrowsError(try NativeBriefingEdition.decode(edition(16), source: .live, now: now))
    }

    func testArchiveSurvivesReopenAndKeepsOnlySevenOlderReadings() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = root.appendingPathComponent("last-good-v1.json")
        defer { try? FileManager.default.removeItem(at: root) }
        for hour in 0...9 {
            let raw = try fixture(title: "Edition \(hour)", date: String(format: "2026-12-02T%02d:00:00Z", hour))
            let repository = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: { _ in raw })
            _ = try await repository.refresh(now: now)
        }
        let reader = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: { _ in Data() })
        let latest = try await reader.refresh(now: now)
        XCTAssertEqual(latest.reading?.edition.items.first?.title, "Edition 9")
        let archived = await reader.history(now: now)
        XCTAssertEqual(archived.map { $0.edition.items[0].title }, (2...8).reversed().map { "Edition \($0)" })
    }

    func testBundleUpdateDoesNotDiscardTheLastReading() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = root.appendingPathComponent("last-good-v1.json")
        defer { try? FileManager.default.removeItem(at: root) }
        let older = try fixture(title: "Previously read", date: "2026-12-02T10:00:00Z")
        let current = try fixture(title: "Bundled", date: "2026-12-03T07:00:00Z")
        let old = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: { _ in older })
        _ = try await old.refresh(now: now)
        let update = NativeBriefingRepository(bundled: { current }, cacheURL: { file }, fetch: { _ in current })
        _ = try await update.refresh(now: now)
        let history = await update.history(now: now)
        XCTAssertEqual(history.map { $0.edition.items[0].title }, ["Previously read"])
    }

    private func fixture(title: String = "Sample", date: String = "2026-12-02T10:00:00Z",
                         link: String = "https://www.cisa.gov/news-events") throws -> Data {
        try JSONSerialization.data(withJSONObject: [
            "version": 1, "generatedAt": date,
            "items": [[
                "title": title, "category": "Tests", "source": "CISA", "summary": "Test snapshot.",
                "date": "2026-12-02", "url": link, "translations": ["en": ["title": 4]]
            ]]
        ], options: [.sortedKeys])
    }

    private func syntheticEdition(count: Int, generatedAt: String = "2026-12-02T10:00:00Z",
                                  articleDate: String = "2026-12-02",
                                  duplicateURL: Bool = false, duplicateID: Bool = false,
                                  sections: Int = 6) throws -> Data {
        let articles: [[String: Any]] = (0..<count).map { index in
            let linkIndex = duplicateURL && index == 1 ? 0 : index
            let item: [String: Any] = [
                "title": "Synthetic test \(index)", "category": "Tests", "source": "Fixture",
                "summary": "Test snapshot.", "date": articleDate,
                "url": "https://github.com/advisories/fixture-\(linkIndex)",
                "ids": ["fixture-\(duplicateID && index == 1 ? 0 : index)"],
                "sections": (0..<sections).map { ["heading": "Section \($0)", "body": "Fixture only."] }
            ]
            return item
        }
        return try JSONSerialization.data(withJSONObject: [
            "version": 1, "generatedAt": generatedAt, "items": articles
        ])
    }

    func testDuplicateArticlesAndIDsAreControlledPerSource() throws {
        let duplicateURL = try syntheticEdition(count: 15, duplicateURL: true)
        XCTAssertThrowsError(try NativeBriefingEdition.decode(duplicateURL, source: .live, now: now))
        XCTAssertThrowsError(try NativeBriefingEdition.decode(duplicateURL, source: .pages, now: now))
        let duplicateID = try syntheticEdition(count: 15, duplicateID: true)
        XCTAssertThrowsError(try NativeBriefingEdition.decode(duplicateID, source: .live, now: now))
        XCTAssertEqual(try NativeBriefingEdition.decode(duplicateID, source: .pages, now: now).items.count, 15)
        let duplicatePagesURL = try syntheticEdition(count: 3, duplicateURL: true, sections: 1)
        XCTAssertThrowsError(try NativeBriefingEdition.decode(duplicatePagesURL, source: .pages, now: now))
    }

    func testFreshnessWindowDependsOnSourceAndOfflineStaysReadable() throws {
        let pages = try NativeBriefingEdition.decode(syntheticEdition(count: 2, sections: 1), source: .pages, now: now)
        let live = try NativeBriefingEdition.decode(syntheticEdition(count: 15), source: .live, now: now)
        let generated = pages.generatedAt
        XCTAssertTrue(pages.isFreshForNetwork(source: .pages, now: generated.addingTimeInterval(47 * 3600)))
        XCTAssertFalse(pages.isFreshForNetwork(source: .pages, now: generated.addingTimeInterval(48 * 3600 + 1)))
        XCTAssertTrue(live.isFreshForNetwork(source: .live, now: generated.addingTimeInterval(23 * 3600)))
        XCTAssertFalse(live.isFreshForNetwork(source: .live, now: generated.addingTimeInterval(24 * 3600 + 1)))
        // Offline decoding keeps old editions; only network acceptance applies the age window.
        XCTAssertEqual(pages.verifiedArticleCount, 2)
        XCTAssertTrue(pages.isPartialEdition)
        XCTAssertFalse(live.isPartialEdition)
        XCTAssertEqual(live.verifiedArticleCount, 15)
    }

    func testPublicationAndRetrievalDatesRemainDistinctAcrossOfflineCache() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = root.appendingPathComponent("last-good-v1.json")
        defer { try? FileManager.default.removeItem(at: root) }
        let raw = try fixture(date: "2026-12-02T10:00:00Z")
        let repo = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: { source in
            if source == .pages { return raw }
            throw NativeBriefingFailure.connection
        })
        let update = try await repo.refresh(now: now)
        let published = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-02T10:00:00Z"))
        XCTAssertEqual(update.reading?.publishedAt, published)
        XCTAssertEqual(update.reading?.retrievedAt, now)
        XCTAssertNotEqual(update.reading?.publishedAt, update.reading?.retrievedAt)

        let reopened = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: { _ in
            throw NativeBriefingFailure.connection
        })
        let offlineValue = await reopened.offline(now: now)
        let offline = try XCTUnwrap(offlineValue)
        XCTAssertEqual(offline.location, .cache)
        XCTAssertEqual(offline.publishedAt, published)
        XCTAssertEqual(offline.retrievedAt, now)
        XCTAssertEqual(offline.edition.items.first?.date, "2026-12-02")
        let muchLaterValue = await reopened.offline(now: now.addingTimeInterval(10 * 86_400))
        let muchLater = try XCTUnwrap(muchLaterValue)
        XCTAssertEqual(muchLater.publishedAt, published)
        XCTAssertEqual(muchLater.retrievedAt, now)
    }

    func testStaleNetworkEditionIsRejectedWhileFreshOneIsAccepted() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = root.appendingPathComponent("last-good-v1.json")
        defer { try? FileManager.default.removeItem(at: root) }
        let stale = try syntheticEdition(count: 15, generatedAt: "2026-11-30T10:00:00Z",
                                         articleDate: "2026-11-30")
        let staleRepo = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: { _ in stale })
        let rejected = try await staleRepo.refresh(now: now)
        XCTAssertNil(rejected.reading)
        XCTAssertEqual(rejected.failures[.live], .malformed)
        let fresh = try syntheticEdition(count: 15, generatedAt: "2026-12-02T10:00:00Z")
        let freshRepo = NativeBriefingRepository(bundled: { Data() }, cacheURL: { file }, fetch: { _ in fresh })
        let accepted = try await freshRepo.refresh(now: now)
        XCTAssertEqual(accepted.reading?.source, .live)
        XCTAssertEqual(accepted.reading?.retrievedAt, now)
    }
}
