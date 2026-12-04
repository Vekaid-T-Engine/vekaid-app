import XCTest

final class NativeWorkBoardJourneyTests: XCTestCase {
    @MainActor
    func testDatedWorkBoardOpensFromWork() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let tab = app.tabBars.buttons["Travail"]
        XCTAssertTrue(tab.waitForExistence(timeout: 12))
        tab.tap()
        let route = app.descendants(matching: .any)["native-work-board-open"].firstMatch
        for _ in 0..<4 where !route.isHittable { app.swipeUp() }
        XCTAssertTrue(route.isHittable)
        route.tap()
        XCTAssertTrue(app.navigationBars["Tableau des travaux"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "pas un état GitHub en direct")).firstMatch.exists)
        let entry = app.descendants(matching: .any)["native-work-board-entry-62"].firstMatch
        for _ in 0..<3 where !entry.isHittable { app.swipeUp() }
        XCTAssertTrue(entry.exists)
    }
}
