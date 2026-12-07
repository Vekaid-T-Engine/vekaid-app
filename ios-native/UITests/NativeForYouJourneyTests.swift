import XCTest

/// Owner directive, §6: Home asks for an optional profile, then suggests existing client
/// screens for it. Real taps on the installed app; no internal screen is ever suggested.
final class NativeForYouJourneyTests: XCTestCase {
    @MainActor
    func testProfileChoiceTailorsHomeAndOpensARealScreen() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        XCTAssertTrue(app.buttons["native-hero-search"].waitForExistence(timeout: 12))

        // The simulator keeps defaults between tests: start from the choice whatever came before.
        let change = app.buttons["native-for-you-change"]
        app.reveal(change, attempts: 2)
        if change.exists { change.tap() }

        let prompt = app.staticTexts["native-for-you-prompt"]
        app.reveal(prompt, attempts: 5)
        XCTAssertEqual(prompt.label, "Quel profil vous ressemble ?")
        for profile in ["beginner", "student", "technician", "developer", "itPro", "cyberSwitch"] {
            XCTAssertTrue(app.buttons["native-for-you-choose-\(profile)"].exists, profile)
        }

        let developer = app.buttons["native-for-you-choose-developer"]
        app.reveal(developer, attempts: 3)
        developer.tap()
        let title = app.staticTexts["native-for-you-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 6))
        XCTAssertEqual(title.label, "Pour vous · Développeur")
        for id in ["release", "missions", "academySecurity"] {
            XCTAssertTrue(app.buttons["native-for-you-open-\(id)"].exists, id)
        }
        XCTAssertFalse(app.buttons["native-for-you-open-live"].exists, "Suggestions follow the profile")

        let release = app.buttons["native-for-you-open-release"]
        app.reveal(release, attempts: 3)
        release.tap()
        XCTAssertTrue(app.navigationBars["Release & Discover"].waitForExistence(timeout: 8))

        // The choice survives a relaunch, and changing it changes the suggestions.
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["native-hero-search"].waitForExistence(timeout: 12))
        app.reveal(title, attempts: 5)
        XCTAssertEqual(title.label, "Pour vous · Développeur")
        app.reveal(change, attempts: 3)
        change.tap()
        let cyber = app.buttons["native-for-you-choose-cyberSwitch"]
        app.reveal(cyber, attempts: 3)
        cyber.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 6))
        XCTAssertEqual(title.label, "Pour vous · Reconversion cybersécurité")
        let security = app.buttons["native-for-you-open-academySecurity"]
        XCTAssertTrue(security.exists)
        XCTAssertFalse(app.buttons["native-for-you-open-release"].exists)
        app.reveal(security, attempts: 3)
        security.tap()
        let academy = app.dockButton("Académie")
        XCTAssertTrue(academy.waitForExistence(timeout: 8))
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: academy)
        XCTAssertEqual(XCTWaiter().wait(for: [selected], timeout: 6), .completed, "La suggestion ouvre l’Académie")
    }

    /// Dot's grid (7 December): the objective changes after the Academy tab was already visited.
    /// The security suggestion must still filter the Academy, and must do so again after the user
    /// cleared the filter.
    @MainActor
    func testSecuritySuggestionAppliesAfterTheAcademyWasVisited() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES"
            // No injected profile: a launch argument would mask the choice made below.
        ]
        continueAfterFailure = false
        app.launch()
        XCTAssertTrue(app.buttons["native-hero-search"].waitForExistence(timeout: 12))

        // 1. Visit the Academy first: its view now exists, without the security filter.
        app.dockButton("Académie").tapDock()
        let clearFocus = app.buttons["academy-onboarding-clear-focus"]
        XCTAssertTrue(app.dockButton("Académie").waitForExistence(timeout: 8))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        XCTAssertFalse(clearFocus.exists, "Pas de filtre sécurité sans demande")

        // 2. Change the objective on Home, then follow the security suggestion.
        app.dockButton("Accueil").tapDock()
        // Whatever an earlier test left (the simulator keeps defaults), reach the profile choice.
        let change = app.buttons["native-for-you-change"]
        app.reveal(change, attempts: 3)
        if change.exists { change.tap() }
        let cyber = app.buttons["native-for-you-choose-cyberSwitch"]
        app.reveal(cyber, attempts: 3)
        cyber.tap()
        let security = app.buttons["native-for-you-open-academySecurity"]
        XCTAssertTrue(security.waitForExistence(timeout: 6))
        app.reveal(security, attempts: 3)
        security.tap()
        XCTAssertTrue(clearFocus.waitForExistence(timeout: 8), "La suggestion filtre l’Académie déjà visitée")

        // 3. The user clears the filter, goes back Home and asks again: the filter comes back.
        clearFocus.tap()
        XCTAssertFalse(clearFocus.waitForExistence(timeout: 2))
        app.dockButton("Accueil").tapDock()
        app.reveal(security, attempts: 5)
        security.tap()
        XCTAssertTrue(clearFocus.waitForExistence(timeout: 8), "Une nouvelle demande s’applique de nouveau")
    }
}
