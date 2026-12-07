import XCTest

/// Owner directive of 7 December 2026: the commercial experience must not show the VEKAID
/// team's internal tools or the owner's own projects. They stay available behind an explicit
/// setting, which the screen itself says is not access control.
final class NativeInternalSpaceJourneyTests: XCTestCase {
    @MainActor
    func testInternalToolsAreHiddenByDefaultAndShownOnlyAfterTheSetting() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()

        // Home: no Guardian, no owner projects, no owner GitHub snapshot.
        XCTAssertTrue(app.buttons["native-hero-search"].waitForExistence(timeout: 12))
        XCTAssertFalse(app.staticTexts["VEKAID Guardian"].exists)
        XCTAssertFalse(app.staticTexts["Projets et agents"].exists)

        // Search does not offer internal screens.
        app.buttons["native-hero-search"].tap()
        let query = app.textFields["native-command-query"]
        XCTAssertTrue(query.waitForExistence(timeout: 8))
        query.tap()
        query.typeWhenFocused("guardian")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(app.buttons["native-command-guardian"].exists, "La recherche n'ouvre pas Guardian par défaut")
        XCTAssertTrue(app.staticTexts["Aucune destination trouvée"].exists)
        let close = app.navigationBars.buttons["Fermer"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 4))
        close.tap()
        XCTAssertTrue(app.dockButton("Veille").waitForExistence(timeout: 8))

        // Veille: client sources remain; internal rows are absent.
        let intel = app.dockButton("Veille")
        intel.tapDock()
        XCTAssertTrue(app.staticTexts["Code Intelligence"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["VEKAID Guardian"].exists)
        XCTAssertFalse(app.staticTexts["Projets et agents"].exists)

        // Work: the owner's pull request board is absent.
        app.dockButton("Travail").tapDock()
        XCTAssertTrue(app.descendants(matching: .any)["native-work-studio-open"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.descendants(matching: .any)["native-work-board-open"].firstMatch.exists)

        // Profil: the setting says what it is, and turning it on shows the internal tools.
        app.dockButton("Profil").tapDock()
        let toggle = app.switches["native-internal-space"]
        app.reveal(toggle, attempts: 5)
        XCTAssertTrue(toggle.isHittable)
        XCTAssertEqual(toggle.label, "Espace interne VEKAID")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "pas un contrôle d’accès")).firstMatch.exists)
        toggle.tap()
        intel.tapDock()
        let guardian = app.staticTexts["VEKAID Guardian"].firstMatch
        app.reveal(guardian, attempts: 3)
        XCTAssertTrue(guardian.exists, "Guardian réapparaît après activation explicite")
    }
}
