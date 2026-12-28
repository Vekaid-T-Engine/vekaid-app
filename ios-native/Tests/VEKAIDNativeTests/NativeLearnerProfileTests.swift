import XCTest
@testable import VEKAIDNative

/// Owner directive, §6: personalization by profile (beginner, student, technician, developer,
/// IT professional, moving into cybersecurity), optional, client screens only.
final class NativeLearnerProfileTests: XCTestCase {
    func testTheSixProfilesOfTheDirectiveExist() {
        XCTAssertEqual(NativeLearnerProfile.allCases.map(\.rawValue),
                       ["beginner", "student", "technician", "developer", "itPro", "cyberSwitch"])
    }

    func testEachProfileSuggestsThreeDistinctClientScreens() {
        for profile in NativeLearnerProfile.allCases {
            XCTAssertEqual(profile.suggestions.count, 3, profile.rawValue)
            XCTAssertEqual(Set(profile.suggestions).count, 3, profile.rawValue)
            for suggestion in profile.suggestions {
                XCTAssertFalse(NativeInternalSpace.internalCommands.contains(suggestion.command),
                               "\(profile.rawValue) suggests an internal screen: \(suggestion.rawValue)")
            }
        }
    }

    func testEverySuggestionIsUsedAndProfilesDiffer() {
        let used = Set(NativeLearnerProfile.allCases.flatMap(\.suggestions))
        XCTAssertEqual(used, Set(NativeLearnerProfile.Suggestion.allCases))
        XCTAssertEqual(Set(NativeLearnerProfile.allCases.map(\.suggestions)).count, NativeLearnerProfile.allCases.count)
    }

    func testCybersecurityProfilesOpenTheSecurityAcademy() {
        XCTAssertEqual(NativeLearnerProfile.cyberSwitch.suggestions.first, .academySecurity)
        XCTAssertEqual(NativeLearnerProfile.Suggestion.academySecurity.command, .academy)
    }

    func testEachProfileHasADistinctExperienceAndAction() {
        for locale in ["fr", "en"] {
            let plans = NativeLearnerProfile.allCases.map { $0.experience(locale) }
            XCTAssertEqual(Set(plans.map(\.headline)).count, 6)
            XCTAssertEqual(Set(plans.map(\.action)).count, 6)
            XCTAssertTrue(plans.allSatisfy { $0.practices.count == 3 && !$0.outcome.isEmpty })
        }
    }

    func testProjectsAreDistinctEditableDraftsAndNeverEvidence() throws {
        for locale in ["fr", "en"] {
            let id = UUID()
            let examples = NativeLearnerProfile.allCases.map { $0.project(id: id, locale: locale) }
            XCTAssertEqual(Set(examples.map(\.title)).count, 6)
            for draft in examples {
                XCTAssertEqual(draft.id, id)
                XCTAssertFalse(draft.completed)
                XCTAssertNil(draft.evidence)
                for field in [draft.outcome, draft.context, draft.constraints, draft.acceptance, draft.tests] {
                    XCTAssertFalse(try XCTUnwrap(field).isEmpty)
                }
                let saved = try XCTUnwrap(NativeMissionChanges.appendNew(draft, to: []))
                XCTAssertEqual(saved, [draft])
                XCTAssertNil(NativeMissionChanges.appendNew(draft, to: saved))
            }
        }
    }

    func testProfilesOpenDifferentTopicsAndRespectChosenTime() throws {
        let profiles = NativeLearnerProfile.allCases
        let domains = try AcademyPracticeBank.domains(locale: "fr")
        XCTAssertEqual(Set(profiles.map(\.practiceDomainIDs)).count, profiles.count)
        for profile in profiles {
            let recommended = AcademyPracticeBank.recommended(for: profile, in: domains)
            XCTAssertEqual(recommended.map(\.id), profile.practiceDomainIDs)
            XCTAssertEqual(Set(recommended.map(\.id)).count, 3)
            let lessons = recommended.flatMap(\.questions)
            let recent = try XCTUnwrap(lessons.first)
            let progress = AcademyProgress(reviews: [recent.id: .answer(correct: true, prior: nil, now: Date())])
            for (minutes, count) in [(5, 2), (15, 5), (30, 10), (0, 5)] {
                let queue = AcademyPracticeBank.mixed(lessons: lessons, progress: progress,
                                                       limit: AcademyPracticeBank.sessionSize(minutes: minutes))
                XCTAssertEqual(queue.count, count)
                XCTAssertEqual(Set(queue.map(\.id)).count, count)
                XCTAssertFalse(queue.contains { $0.id == recent.id })
            }
        }
    }

    func testStoredValueNeverGuesses() {
        XCTAssertNil(NativeLearnerProfile.stored(""))
        XCTAssertNil(NativeLearnerProfile.stored("Developer"))
        XCTAssertNil(NativeLearnerProfile.stored("admin"))
        XCTAssertEqual(NativeLearnerProfile.stored("itPro"), .itPro)
    }

    func testProfileBelongsToTheAccountSpace() {
        XCTAssertTrue(NativeAccounts.personalKeys.contains(NativeLearnerProfile.storageKey))
        let account = UUID()
        XCTAssertEqual(NativeAccounts.Space.account(account).key(NativeLearnerProfile.storageKey),
                       "vekaid.account.\(account.uuidString.lowercased()).\(NativeLearnerProfile.storageKey)")
    }

    func testCopyCoversAllSupportedLanguages() {
        for locale in NativeShellLocale.supported {
            XCTAssertTrue(NativeLearnerProfileCopy.isComplete(locale), locale)
            let names = NativeLearnerProfile.allCases.map { $0.name(locale) }
            XCTAssertEqual(Set(names).count, names.count, "duplicate profile names in \(locale)")
            for suggestion in NativeLearnerProfile.Suggestion.allCases {
                XCTAssertFalse(suggestion.title(.resolve(locale, systemIdentifier: "fr")).isEmpty, "\(locale) \(suggestion)")
            }
        }
        XCTAssertEqual(NativeLearnerProfileCopy.text(.forYou, "fr"), "Pour vous")
        XCTAssertEqual(NativeLearnerProfile.developer.name("en"), "Developer")
        XCTAssertEqual(NativeLearnerProfileCopy.row("xx"), NativeLearnerProfileCopy.row("fr"))
    }
}
