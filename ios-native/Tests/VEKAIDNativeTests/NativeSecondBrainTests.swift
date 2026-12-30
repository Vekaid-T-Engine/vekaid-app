import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeSecondBrainTests: XCTestCase {
    private func entry(_ id: String, _ date: String = "2026-11-30T12:31:45.123Z") -> NativeWorkspace.Entry {
        .init(id: id, date: date, title: "Note \(id)", body: "Contenu \(id)")
    }

    private func parisCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }

    func testDeletedAndRestoredNotesReconcileLinksWithoutDuplicates() throws {
        let a = entry("a"), b = entry("b"), c = entry("c")
        let studio = entry("s")
        let nodeA = NativeWorkspaceNode(.notes, a)
        let nodeB = NativeWorkspaceNode(.notes, b)
        let nodeC = NativeWorkspaceNode(.notes, c)
        let nodeS = NativeWorkspaceNode(.studio, studio)
        let edgeAB = NativeWorkspaceEdge(id: UUID(), from: nodeA, to: nodeB)
        let edgeAC = NativeWorkspaceEdge(id: UUID(), from: nodeA, to: nodeC)
        let duplicateAB = NativeWorkspaceEdge(id: UUID(), from: nodeB, to: nodeA)
        let selfLoop = NativeWorkspaceEdge(id: UUID(), from: nodeA, to: nodeA)
        let crossGroup = NativeWorkspaceEdge(id: UUID(), from: nodeA, to: nodeS)
        let links = [edgeAB, edgeAC, duplicateAB, selfLoop, crossGroup]

        var withoutC = NativeWorkspace.Snapshot()
        withoutC[.notes] = [a, b]
        withoutC[.studio] = [studio]
        let reconciledWithoutC = NativeWorkspaceLinkRules.reconcile(links, in: withoutC)
        XCTAssertEqual(reconciledWithoutC.map(\.id), [edgeAB.id, crossGroup.id])
        let encoded = try XCTUnwrap(NativeWorkspaceLinkRules.encode(reconciledWithoutC))
        XCTAssertEqual(NativeWorkspaceLinkRules.decode(encoded), reconciledWithoutC)

        let trash = [NativeWorkspace.TrashRecord(id: UUID(), group: .notes, entry: c, index: 2, removedAt: Date())]
        let retainedWhileTrashed = NativeWorkspaceLinkRules.reconcile(links, in: withoutC, trash: trash)
        XCTAssertEqual(Set(retainedWhileTrashed.map(\.id)), Set([edgeAB.id, edgeAC.id, crossGroup.id]))

        var restored = withoutC
        restored[.notes] = [a, b, c]
        let reconciledAfterRestore = NativeWorkspaceLinkRules.reconcile(links, in: restored)
        XCTAssertEqual(Set(reconciledAfterRestore.map(\.id)), Set([edgeAB.id, edgeAC.id, crossGroup.id]))
        XCTAssertEqual(reconciledAfterRestore.count, 3)

        var empty = NativeWorkspace.Snapshot()
        empty[.notes] = [a]
        XCTAssertTrue(NativeWorkspaceLinkRules.reconcile(links, in: empty).isEmpty)

        let duplicateID = try JSONEncoder().encode([edgeAB, NativeWorkspaceEdge(id: edgeAB.id, from: nodeA, to: nodeC)])
        XCTAssertNil(NativeWorkspaceLinkRules.decode(duplicateID))
    }

    func testCalendarBoundsAreInclusiveDayStartAndExclusiveTomorrowAcrossDST() throws {
        let calendar = parisCalendar()
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 12)))
        let today = try XCTUnwrap(NativeUnifiedSearchDateRange.today.bounds(now: now, calendar: calendar))
        XCTAssertEqual(today.lowerBound, calendar.startOfDay(for: now))
        XCTAssertEqual(today.upperBound, try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 30))))
        XCTAssertNil(NativeUnifiedSearchDateRange.all.bounds(now: now, calendar: calendar))

        let week = try XCTUnwrap(NativeUnifiedSearchDateRange.week.bounds(now: now, calendar: calendar))
        XCTAssertEqual(week.lowerBound, try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 23))))
        XCTAssertEqual(week.upperBound, try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 30))))
        XCTAssertTrue(week.contains(week.lowerBound))
        XCTAssertFalse(week.contains(week.upperBound))
        XCTAssertFalse(week.contains(week.lowerBound.addingTimeInterval(-1)))
        XCTAssertEqual(week.upperBound.timeIntervalSince(week.lowerBound), 7 * 86_400 - 3_600, accuracy: 1)

        let month = try XCTUnwrap(NativeUnifiedSearchDateRange.month.bounds(now: now, calendar: calendar))
        XCTAssertEqual(month.lowerBound, try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 2, day: 28))))
        XCTAssertEqual(month.upperBound, week.upperBound)
    }

    func testActivityWeekWindowAndReviewDateUseCalendarDays() throws {
        let calendar = parisCalendar()
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 12)))
        let window = NativeWorkspaceActivityWindow.lastSevenDays(now: now, calendar: calendar)
        XCTAssertEqual(window.lowerBound, try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 23))))
        XCTAssertEqual(window.upperBound, try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 30))))
        XCTAssertTrue(window.contains(window.lowerBound))
        XCTAssertFalse(window.contains(window.upperBound))

        let beforeDST = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 23)))
        let next = NativeWorkspaceActivityWindow.nextReview(after: beforeDST, count: 1, calendar: calendar)
        let parts = calendar.dateComponents([.year, .month, .day, .hour], from: next)
        XCTAssertEqual(parts.year, 2026)
        XCTAssertEqual(parts.month, 3)
        XCTAssertEqual(parts.day, 31)
        XCTAssertEqual(parts.hour, 23)
        let clamped = NativeWorkspaceActivityWindow.nextReview(after: beforeDST, count: 99, calendar: calendar)
        XCTAssertEqual(calendar.dateComponents([.month, .day, .hour], from: clamped).day, 18)
        XCTAssertEqual(calendar.dateComponents([.month, .day, .hour], from: clamped).hour, 23)
    }

    func testSearchDateParserRejectsImpossibleDatesAndKeepsDayBoundaries() throws {
        let calendar = Calendar.current
        let parsed = try XCTUnwrap(NativeUnifiedSearchDateParser.date("2026-12-30"))
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: parsed)
        XCTAssertEqual(parts.year, 2026)
        XCTAssertEqual(parts.month, 12)
        XCTAssertEqual(parts.day, 30)
        XCTAssertEqual(parts.hour, 0)
        XCTAssertEqual(parts.minute, 0)
        XCTAssertNil(NativeUnifiedSearchDateParser.date("2026-02-31"))
        XCTAssertNil(NativeUnifiedSearchDateParser.date("2026-13-01"))
        XCTAssertNil(NativeUnifiedSearchDateParser.date("2026-1-1"))
        let iso = try XCTUnwrap(NativeUnifiedSearchDateParser.date("2026-12-30T10:15:00Z"))
        XCTAssertEqual(iso.timeIntervalSince1970, 1798625700, accuracy: 0.001)
    }

    func testSearchHistoryDisabledClearsDataAndEnabledKeepsBoundedRecentTerms() throws {
        let stored = try JSONEncoder().encode(["alpha", "beta"])
        XCTAssertEqual(NativeSearchHistory.terms(from: stored, enabled: true), ["alpha", "beta"])
        XCTAssertTrue(NativeSearchHistory.terms(from: stored, enabled: false).isEmpty)
        XCTAssertTrue(NativeSearchHistory.cleared(enabled: false, data: stored).isEmpty)
        XCTAssertEqual(NativeSearchHistory.cleared(enabled: true, data: stored), stored)
        XCTAssertTrue(NativeSearchHistory.adding("gamma", to: stored, enabled: false).isEmpty)

        var data = Data()
        for index in 0..<15 {
            data = NativeSearchHistory.adding("terme \(index)", to: data, enabled: true)
        }
        let terms = NativeSearchHistory.terms(from: data, enabled: true)
        XCTAssertEqual(terms.count, 12)
        XCTAssertEqual(terms.first, "terme 14")
        XCTAssertEqual(terms.last, "terme 3")
        data = NativeSearchHistory.adding("terme 14", to: data, enabled: true)
        XCTAssertEqual(NativeSearchHistory.terms(from: data, enabled: true).count, 12)
        XCTAssertEqual(NativeSearchHistory.terms(from: data, enabled: true).first, "terme 14")

        let beforeInvalid = data
        XCTAssertEqual(NativeSearchHistory.adding("   ", to: data, enabled: true), beforeInvalid)
        XCTAssertEqual(NativeSearchHistory.adding(String(repeating: "a", count: 121), to: data, enabled: true), beforeInvalid)
        let corrupt = Data("not-json".utf8)
        XCTAssertTrue(NativeSearchHistory.terms(from: corrupt, enabled: true).isEmpty)
    }

    func testAccountLoadTokenRejectsResultsAfterSpaceSwitch() throws {
        let name = "vekaid.tests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let first = UUID(), second = UUID()
        defaults.set(first.uuidString, forKey: NativeAccounts.activeSpaceKey)
        let token = NativeAccountLoadToken(defaults: defaults)
        XCTAssertTrue(token.matchesCurrent(defaults))
        let firstKey = token.space.key("history")
        XCTAssertTrue(firstKey.hasPrefix("vekaid.account."))
        defaults.set(second.uuidString, forKey: NativeAccounts.activeSpaceKey)
        XCTAssertFalse(token.matchesCurrent(defaults))
        let secondKey = NativeAccounts.activeSpace(defaults).key("history")
        XCTAssertNotEqual(firstKey, secondKey)
        XCTAssertTrue(secondKey.contains(second.uuidString.lowercased()))
    }
}
