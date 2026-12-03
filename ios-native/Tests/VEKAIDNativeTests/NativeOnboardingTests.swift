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
