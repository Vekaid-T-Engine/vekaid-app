import XCTest

/// Dot's audit (7 December): guest storage was shared by everyone on the device. Personal data
/// now lives in the active space (NativeAccounts). Two fresh account spaces, A and B, on the
/// installed app: what A writes, B never sees, and A finds it again after a relaunch.
///
/// This test chooses the space by a read-only launch argument. This proves the
/// storage separation, not authentication.
final class NativeAccountSpaceJourneyTests: XCTestCase {
    private func launch(space: String) -> XCUIApplication {
        // A new process gets a new XCTest proxy and queries. Never resolve a previous
        // process’s accessibility elements while the next account is starting.
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.activeSpace.v1", space
        ]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        XCTAssertTrue(app.buttons.matching(identifier: "native-hero-search").firstMatch.waitForExistence(timeout: 12))
        return app
    }

    private func close(_ app: XCUIApplication) {
        app.terminate()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: 30))
    }

    private func addMission(_ app: XCUIApplication, _ title: String) {
        let missions = app.buttons["native-home-open-missions"]
        // Selecting a profile leaves the viewport lower than the primary
        // actions. Scroll toward the top, rather than farther down when an
        // off-screen element is absent from the accessibility snapshot.
        let canvas = app.scrollViews.firstMatch
        for _ in 0..<6 {
            if missions.exists && missions.isHittable { break }
            let start = canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.28))
            let end = canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(missions.waitForExistence(timeout: 8))
        XCTAssertTrue(missions.isHittable, "The primary missions action must be reachable after choosing a profile")
        missions.tap()
        let field = app.textFields["Titre"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        field.tap()
        field.typeWhenFocused(title)
        app.buttons["Ajouter"].tap()
        let row = app.staticTexts[title]
        app.reveal(row, attempts: 2)
        let shown = row.waitForExistence(timeout: 6)
        if !shown {
            // Diagnostic only (SDK 26 runs 48443705951/48451315933): the job keeps no screenshot on
            // failure, so print what is on screen. Fictitious data; the assertion below is unchanged.
            print("ACCOUNT-SPACE-DIAGNOSTIC field=\(app.textFields["native-mission-new-title"].value ?? "nil")")
            print("ACCOUNT-SPACE-DIAGNOSTIC tree:\n\(app.debugDescription)")
        }
        XCTAssertTrue(shown, title)
    }

    private func choose(_ app: XCUIApplication, _ profile: String) {
        let button = app.buttons["native-for-you-choose-\(profile)"]
        app.reveal(button, attempts: 5)
        XCTAssertTrue(button.exists, "Un espace neuf demande le profil")
        button.tap()
        XCTAssertTrue(app.staticTexts["native-for-you-title"].waitForExistence(timeout: 6))
    }

    private func missionsShown(_ app: XCUIApplication, _ title: String) -> Bool {
        app.dockButton("Travail").tapDock()
        let row = app.staticTexts[title]
        app.reveal(row, attempts: 3)
        return row.exists
    }

    @MainActor
    func testTwoAccountsOnOneDeviceKeepTheirOwnData() {
        continueAfterFailure = false
        let a = UUID().uuidString, b = UUID().uuidString
        let missionA = "Mission A " + String(a.prefix(6)), missionB = "Mission B " + String(b.prefix(6))
        var app = launch(space: a)
        let profileTitle = "native-for-you-title"
        choose(app, "developer")
        XCTAssertEqual(app.staticTexts[profileTitle].label, "Pour vous · Développeur")
        addMission(app, missionA)
        close(app)

        app = launch(space: b)
        XCTAssertFalse(app.staticTexts[profileTitle].exists, "B ne voit pas le profil de A")
        choose(app, "student")
        addMission(app, missionB)
        XCTAssertFalse(app.staticTexts[missionA].exists, "B ne voit pas les missions de A")
        close(app)

        app = launch(space: a)
        app.reveal(app.staticTexts[profileTitle], attempts: 5)
        XCTAssertEqual(app.staticTexts[profileTitle].label, "Pour vous · Développeur", "A retrouve son profil")
        XCTAssertTrue(missionsShown(app, missionA), "A retrouve sa mission")
        XCTAssertFalse(app.staticTexts[missionB].exists, "A ne voit pas les missions de B")
    }
}
