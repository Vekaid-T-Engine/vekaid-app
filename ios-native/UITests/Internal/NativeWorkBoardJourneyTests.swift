import XCTest

final class NativeWorkBoardJourneyTests: XCTestCase {
    @MainActor
    func testDatedWorkBoardOpensFromWork() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.internalSpace.v1", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let tab = app.dockButton("Travail")
        XCTAssertTrue(tab.waitForExistence(timeout: 12))
        tab.tapDock()
        let route = app.descendants(matching: .any)["native-work-board-open"].firstMatch
        app.reveal(route, attempts: 4)
        XCTAssertTrue(route.isHittable)
        route.tap()
        XCTAssertTrue(app.navigationBars["Tableau des travaux"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "pas un état GitHub en direct")).firstMatch.exists)
        let entry = app.descendants(matching: .any)["native-work-board-entry-62"].firstMatch
        app.reveal(entry, attempts: 3)
        XCTAssertTrue(entry.exists)
    }
}
