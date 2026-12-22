import XCTest

/// Commercial Studio (owner decision, 7 December 2026): each card holds the user's own projects of
/// that kind, stored with their missions, and nothing from the owner's catalogue.
final class NativeClientStudioJourneyTests: XCTestCase {
    @MainActor
    func testStudioCardsHoldTheUsersOwnProjectsOfEachKind() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let project = "Projet image " + String(UUID().uuidString.prefix(6))

        openStudio(app)
        let image = app.descendants(matching: .any)["native-studio-kind-image"].firstMatch
        XCTAssertTrue(image.waitForExistence(timeout: 8))
        image.tap()
        XCTAssertTrue(app.navigationBars["Image Studio"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.navigationBars["Écosystème"].exists, "Pas de catalogue du propriétaire")

        // A real project: created here, saved in the user's missions.
        let create = app.descendants(matching: .any)["native-studio-new-image"].firstMatch
        XCTAssertTrue(create.waitForExistence(timeout: 8))
        create.tap()
        let title = app.textFields["native-mission-editor-title"]
        let save = app.buttons["Enregistrer"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertFalse(save.isEnabled, "Pas de projet sans titre")
        title.tap()
        title.typeWhenFocused(project)
        XCTAssertTrue(save.isEnabled)
        save.tap()
        let listed = app.staticTexts[project]
        XCTAssertTrue(listed.waitForExistence(timeout: 8), "Le projet apparaît dans sa carte")

        // Another kind does not show it.
        app.navigationBars["Image Studio"].buttons.firstMatch.tap()
        let video = app.descendants(matching: .any)["native-studio-kind-video"].firstMatch
        XCTAssertTrue(video.waitForExistence(timeout: 8))
        video.tap()
        XCTAssertTrue(app.navigationBars["AI Video Factory"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts[project].exists, "Un projet image n’apparaît pas dans la vidéo")

        // Persisted with the user's missions: still there after a relaunch, in Studio and in Work.
        app.terminate()
        app.launch()
        openStudio(app)
        XCTAssertTrue(image.waitForExistence(timeout: 8))
        image.tap()
        XCTAssertTrue(app.staticTexts[project].waitForExistence(timeout: 8), "Le projet est conservé")
    }

    @MainActor
    private func openStudio(_ app: XCUIApplication) {
        let work = app.dockButton("Travail")
        XCTAssertTrue(work.waitForExistence(timeout: 12))
        work.tapDock()
        let studio = app.descendants(matching: .any)["native-work-studio-open"].firstMatch
        XCTAssertTrue(studio.waitForExistence(timeout: 8))
        studio.tap()
        XCTAssertTrue(app.navigationBars["Studio"].waitForExistence(timeout: 8))
    }
}
