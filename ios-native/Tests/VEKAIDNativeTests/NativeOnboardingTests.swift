import XCTest
@testable import VEKAIDNative

final class NativeOnboardingTests: XCTestCase {
    func testSixDistinctGoalsOpenExistingNativeDestinationsAndSkipOpensHome() {
        let goals = NativeOnboarding.Goal.allCases
        let actual = goals.map { NativeOnboarding.finish($0) }
        XCTAssertEqual(goals.count, 6)
        XCTAssertEqual(actual, [.academy, .academySecurity, .work, .live, .agents, .briefing])
        XCTAssertEqual(NativeOnboarding.finish(nil), .home)
    }

    func testOnboardingUsesCompleteCopyInSixteenShellLanguages() {
        XCTAssertEqual(NativeShellLocale.supported.count, 16)
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeOnboarding.hasCompleteCopy(code), code)
            let titles = NativeOnboarding.Goal.allCases.map { NativeOnboarding.title($0, locale: code) }
            XCTAssertEqual(Set(titles).count, 6, code)
        }
    }

    func testPersonalSetupCopyIsCompleteAndInterpolatedInSixteenLanguages() {
        XCTAssertEqual(NativeShellLocale.supported.count, 16)
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativePersonalSetupCopy.hasCompleteCopy(code), code)
            for key in NativePersonalSetupCopy.Key.allCases {
                XCTAssertFalse(NativePersonalSetupCopy.text(key, code).isEmpty, "\(code) \(key)")
            }
            XCTAssertTrue(NativePersonalSetupCopy.minutes(15, code).contains("15"), code)
            XCTAssertTrue(NativePersonalSetupCopy.greeting("Ada", code).contains("Ada"), code)
            XCTAssertFalse(NativePersonalSetupCopy.minutes(5, code).contains("{n}"), code)
            XCTAssertFalse(NativePersonalSetupCopy.greeting("Ada", code).contains("{name}"), code)
        }
    }

    func testPersonalSetupHasSevenStepsAndNamesAllSixProfilesInSixteenLanguages() {
        XCTAssertEqual(NativePersonalSetup.stepCount, 7)
        XCTAssertEqual(NativeLearnerProfile.allCases.count, 6)
        for code in NativeShellLocale.supported {
            let names = NativeLearnerProfile.allCases.map { $0.name(code) }
            XCTAssertTrue(names.allSatisfy { !$0.isEmpty }, code)
            XCTAssertEqual(Set(names).count, 6, code)
            for profile in NativeLearnerProfile.allCases {
                let plan = profile.experience(code)
                XCTAssertFalse(plan.headline.isEmpty, "\(code) \(profile.rawValue)")
                XCTAssertFalse(plan.action.isEmpty, "\(code) \(profile.rawValue)")
            }
        }
    }

    func testWalkthroughOnlyAdvancesOnRealDestinationsAndNeverRestartsItself() {
        XCTAssertEqual(NativeHomeWalkthrough.inactive.visitingWork(), .inactive)
        XCTAssertEqual(NativeHomeWalkthrough.inactive.visitingAcademy(), .inactive)
        XCTAssertEqual(NativeHomeWalkthrough.missions.visitingWork(), .academy)
        XCTAssertEqual(NativeHomeWalkthrough.academy.visitingWork(), .academy)
        XCTAssertEqual(NativeHomeWalkthrough.academy.visitingAcademy(), .finished)
        XCTAssertEqual(NativeHomeWalkthrough.missions.visitingAcademy(), .finished)
        XCTAssertEqual(NativeHomeWalkthrough.finished.visitingWork(), .finished)
        XCTAssertEqual(NativeHomeWalkthrough.finished.visitingAcademy(), .finished)
    }

    func testWalkthroughCopyCoversEverySupportedLocale() {
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeHomeWalkthrough.hasCompleteCopy(code), code)
            XCTAssertNotNil(NativeHomeWalkthrough.missions.message(code))
            XCTAssertNotNil(NativeHomeWalkthrough.academy.message(code))
            XCTAssertNil(NativeHomeWalkthrough.finished.message(code))
            XCTAssertFalse(NativeHomeWalkthrough.replayTitle(code).isEmpty)
        }
    }

    func testProductGuideCoversAllSixRealRoutesInEveryLanguage() {
        XCTAssertEqual(NativeProductGuideDestination.allCases.count, 6)
        for code in NativeShellLocale.supported {
            XCTAssertTrue(NativeProductGuideCopy.hasCompleteCopy(code), code)
            XCTAssertFalse(NativeProductGuideCopy.purpose(code).isEmpty)
            let locale = NativeShellLocale.resolve(code, systemIdentifier: code)
            for route in NativeProductGuideDestination.allCases {
                XCTAssertFalse(route.title(locale).isEmpty)
                XCTAssertFalse(NativeProductGuideCopy.instruction(route, code).isEmpty)
            }
        }
    }

    func testCybersecurityFocusIsARealSubsetOfTheOfflineLibrary() throws {
        let index = try AcademyCatalog.index()
        for code in index.locales {
            let language = try AcademyCatalog.language(code, index: index)
            let security = language.lessons.filter { NativeOnboarding.isCybersecurityLesson($0.id) }
            XCTAssertEqual(security.map(\.id), [5, 6, 7, 9, 25, 26, 27, 31, 32], code)
            XCTAssertLessThan(security.count, language.lessons.count, code)
        }
    }
}
