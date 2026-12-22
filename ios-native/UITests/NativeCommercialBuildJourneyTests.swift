import XCTest

/// Commercial app (com.vekaid.app). Owner decision of 7 December 2026: the owner space is not
/// in the commercial build. No internal row, no internal search result, no setting to turn it
/// on, even when a preference asking for it is injected at launch. The internal app keeps the
/// original journey (Internal/NativeInternalSpaceJourneyTests.swift).
final class NativeCommercialBuildJourneyTests: XCTestCase {
    @MainActor
    func testOwnerSpaceCannotBeTurnedOnInTheCommercialApp() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            // A stored or injected preference must not be enough: the data is not in this build.
            "-vekaid.native.internalSpace.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()

        XCTAssertTrue(app.buttons["native-hero-search"].waitForExistence(timeout: 12))
        XCTAssertFalse(app.staticTexts["VEKAID Guardian"].exists)
        XCTAssertFalse(app.staticTexts["Projets et agents"].exists)

        app.buttons["native-hero-search"].tap()
        let query = app.textFields["native-command-query"]
        XCTAssertTrue(query.waitForExistence(timeout: 8))
        query.tap()
        query.typeWhenFocused("guardian")
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(app.buttons["native-command-guardian"].exists)
        let close = app.navigationBars.buttons["Fermer"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 4))
        close.tap()

        let intel = app.dockButton("Veille")
        intel.tapDock()
        XCTAssertTrue(app.staticTexts["Code Intelligence"].waitForExistence(timeout: 8))
        for route in ["guardian", "security", "ecosystem", "github", "claude", "availability"] {
            XCTAssertFalse(app.descendants(matching: .any)["intelligence-route-\(route)"].firstMatch.exists, route)
        }

        app.dockButton("Travail").tapDock()
        XCTAssertTrue(app.descendants(matching: .any)["native-work-studio-open"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.descendants(matching: .any)["native-work-board-open"].firstMatch.exists)

        app.dockButton("Profil").tapDock()
        let update = app.descendants(matching: .any)["native-update-center"].firstMatch
        app.reveal(update, attempts: 6)
        XCTAssertTrue(update.exists, "Le bas de l’écran Profil est atteint")
        XCTAssertFalse(app.switches["native-internal-space"].exists, "Aucun réglage d’espace interne dans l’app commerciale")
    }
}
