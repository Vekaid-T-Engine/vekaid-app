import XCTest

final class NativeSectionNavigationJourneyTests: XCTestCase {
    @MainActor
    func testSwitchingTabsKeepsAnUnsubmittedMissionDraft() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO"
        ]
        continueAfterFailure = false
        app.launch()
        let work = app.tabBars.buttons["Travail"]
        XCTAssertTrue(work.waitForExistence(timeout: 12))
        work.tap()
        let draft = app.textFields["native-mission-new-title"]
        XCTAssertTrue(draft.waitForExistence(timeout: 8))
        draft.tap()
        draft.typeText("Brouillon de recette\n")
        let home = app.tabBars.buttons["Accueil"]
        XCTAssertTrue(home.isHittable)
        home.tap()
        XCTAssertTrue(app.staticTexts["Contrôle des missions"].waitForExistence(timeout: 8))
        work.tap()
        XCTAssertTrue(draft.waitForExistence(timeout: 8))
        XCTAssertEqual(draft.value as? String, "Brouillon de recette")
        let board = app.descendants(matching: .any)["native-work-board-open"].firstMatch
        for _ in 0..<3 where !board.isHittable { app.swipeUp() }
        XCTAssertTrue(board.isHittable)
        board.tap()
        let child = app.navigationBars["Tableau des travaux"]
        XCTAssertTrue(child.waitForExistence(timeout: 8))
        home.tap()
        XCTAssertTrue(app.staticTexts["Contrôle des missions"].waitForExistence(timeout: 8))
        work.tap()
        XCTAssertTrue(child.waitForExistence(timeout: 8), "Switching tabs keeps the pushed navigation destination")
    }
}
