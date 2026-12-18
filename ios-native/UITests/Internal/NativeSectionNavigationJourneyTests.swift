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
        let expectedDraft = "Brouillon de recette"
        draft.typeWhenFocused(expectedDraft + "\n")
        XCTAssertEqual(draft.valueAfterTyping(expectedDraft), expectedDraft,
                       "Submitting the keyboard must retain the unsubmitted mission draft")
        // The Return key dismisses the software keyboard without saving the draft.
        // Wait for that real UI state before targeting the floating dock.
        let keyboardDismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"),
            object: app.keyboards.firstMatch
        )
        XCTAssertEqual(XCTWaiter.wait(for: [keyboardDismissed], timeout: 8), .completed,
                       "The keyboard must be dismissed before switching sections")
        let home = app.dockButton("Accueil")
        XCTAssertTrue(home.waitForExistence(timeout: 12))
        // XCTest can throw on isHittable for the floating overlay even when its
        // physical centre is reachable (run 50181348155). Verify the real target
        // and use the established coordinate tap, then assert navigation below.
        let homeFrame = home.frame
        XCTAssertFalse(homeFrame.isEmpty, "The Home dock button must have a visible frame")
        XCTAssertTrue(app.frame.contains(CGPoint(x: homeFrame.midX, y: homeFrame.midY)),
                      "The centre of the Home dock button must be on screen")
        home.tapDock()
        XCTAssertTrue(app.staticTexts["Contrôle des missions"].waitForExistence(timeout: 8))
        work.tapDock()
        XCTAssertTrue(draft.waitForExistence(timeout: 8))
        XCTAssertEqual(draft.value as? String, expectedDraft)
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
