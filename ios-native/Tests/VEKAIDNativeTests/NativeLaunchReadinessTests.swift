import XCTest
import UserNotifications
@testable import VEKAIDNative

final class NativeLaunchReadinessTests: XCTestCase {
    func testReminderOnlyAcceptsValidClockTime() throws {
        let time = try XCTUnwrap(NativeAcademyReminder.components(hour: 18, minute: 30))
        XCTAssertEqual(time.hour, 18)
        XCTAssertEqual(time.minute, 30)
        XCTAssertNil(time.day)
        XCTAssertNil(NativeAcademyReminder.components(hour: 24, minute: 0))
        XCTAssertNil(NativeAcademyReminder.components(hour: 12, minute: 60))
        XCTAssertNil(NativeAcademyReminder.components(hour: -1, minute: 0))
    }

    func testReminderModesUseOneIdentifierAndNonRepeatingInactivity() throws {
        let daily = try XCTUnwrap(NativeAcademyReminder.trigger(mode: .daily, hour: 18, minute: 30) as? UNCalendarNotificationTrigger)
        XCTAssertTrue(daily.repeats)
        XCTAssertEqual(daily.dateComponents.hour, 18)
        let away = try XCTUnwrap(NativeAcademyReminder.trigger(mode: .inactivity, hour: 0, minute: 0) as? UNTimeIntervalNotificationTrigger)
        XCTAssertFalse(away.repeats)
        XCTAssertEqual(away.timeInterval, 259200)
        XCTAssertNil(NativeAcademyReminder.trigger(mode: .daily, hour: 24, minute: 0))
        XCTAssertEqual(NativeAcademyReminder.identifier, "vekaid.academy.daily-review.v1")
    }

    func testReminderModeIsExplicitAndUnknownValueIsDisabled() throws {
        let suite = "NativeReminderTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        XCTAssertNil(NativeAcademyReminder.mode(defaults))
        defaults.set("unknown", forKey: NativeAcademyReminder.modeKey)
        XCTAssertNil(NativeAcademyReminder.mode(defaults))
        defaults.set(NativeAcademyReminderMode.inactivity.rawValue, forKey: NativeAcademyReminder.modeKey)
        XCTAssertEqual(NativeAcademyReminder.mode(defaults), .inactivity)
        defaults.removeObject(forKey: NativeAcademyReminder.modeKey)
        XCTAssertNil(NativeAcademyReminder.mode(defaults))
    }

    func testFeedbackIsExplicitAndBounded() {
        XCTAssertNil(NativeFeedbackDraft.make(category: "Bug", message: " \n", version: nil))
        XCTAssertNil(NativeFeedbackDraft.make(category: "Bug", message: String(repeating: "a", count: 2001), version: nil))
        XCTAssertEqual(NativeFeedbackDraft.make(category: "Bug", message: "  Example  ", version: nil), "VEKAID · Bug\n\nExample")
        XCTAssertEqual(NativeFeedbackDraft.make(category: "Bug", message: "Example", version: "1 (2)"), "VEKAID · Bug\nVEKAID 1 (2)\n\nExample")
    }

    func testFeedbackTitleAndPublicLinks() {
        XCTAssertEqual(NativeFeedbackDraft.make(category: "Idea", message: "Body", version: nil, title: "  Better review  "),
                       "VEKAID · Idea\nBetter review\n\nBody")
        XCTAssertNil(NativeFeedbackDraft.make(category: "Idea", message: "Body", version: nil,
                                              title: String(repeating: "a", count: 121)))
        XCTAssertEqual(NativeFeedbackCommunity.issues.absoluteString,
                       "https://github.com/Vekaid-T-Engine/vekaid-app/issues")
        XCTAssertEqual(NativeFeedbackCommunity.newIssue.absoluteString,
                       "https://github.com/Vekaid-T-Engine/vekaid-app/issues/new")
        XCTAssertNil(NativeFeedbackCommunity.issues.query)
        XCTAssertNil(NativeFeedbackCommunity.newIssue.query)
    }

    func testNewCopyIsPresentInBothLanguagesAndFallback() {
        for key in NativeLaunchCopy.Key.allCases {
            for locale in NativeShellLocale.supported {
                XCTAssertFalse(NativeLaunchCopy.text(key, locale).isEmpty)
            }
        }
    }
}
