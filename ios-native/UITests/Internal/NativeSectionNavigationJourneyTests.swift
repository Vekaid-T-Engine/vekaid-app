import XCTest

final class NativeSectionNavigationJourneyTests: XCTestCase {
    @MainActor
    func testSwitchingTabsKeepsAnUnsubmittedMissionDraft() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.internalSpace.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO"
        ]
        continueAfterFailure = false
        app.launch()
        let work = app.dockButton("Travail")
        XCTAssertTrue(work.waitForExistence(timeout: 12))
        work.tapDock()
        let draft = app.textFields["native-mission-new-title"]
        XCTAssertTrue(draft.waitForExistence(timeout: 8))
        draft.tap()
        draft.typeWhenFocused("Brouillon de recette\n")
        let home = app.dockButton("Accueil")
        XCTAssertTrue(home.isHittable)
        home.tapDock()
        XCTAssertTrue(app.staticTexts["Contrôle des missions"].waitForExistence(timeout: 8))
        work.tapDock()
        XCTAssertTrue(draft.waitForExistence(timeout: 8))
        XCTAssertEqual(draft.value as? String, "Brouillon de recette")
        let board = app.descendants(matching: .any)["native-work-board-open"].firstMatch
        app.reveal(board, attempts: 3)
        XCTAssertTrue(board.isHittable)
        board.tap()
        let child = app.navigationBars["Tableau des travaux"]
        XCTAssertTrue(child.waitForExistence(timeout: 8))
        home.tapDock()
        XCTAssertTrue(app.staticTexts["Contrôle des missions"].waitForExistence(timeout: 8))
        work.tapDock()
        XCTAssertTrue(child.waitForExistence(timeout: 8), "Switching tabs keeps the pushed navigation destination")
    }
}
