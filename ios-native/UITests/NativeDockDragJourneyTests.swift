import XCTest

/// Historical touch dock (Web PRs #136, #140, #141), driven with real press-and-drag gestures.
final class NativeDockDragJourneyTests: XCTestCase {
    private func launch(language: String, locale: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
            "-vekaid.native.academy.locale.v1", language,
            "-vekaid.native.reduceMotion.v1", "NO"
        ]
        continueAfterFailure = false
        app.launch()
        return app
    }

    private func item(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        if #available(iOS 26.0, *) {
            let fr = ["home": "Accueil", "work": "Travail", "academy": "Académie", "intelligence": "Veille", "you": "Profil"]
            let ar = ["home": "الرئيسية", "work": "العمل", "academy": "الأكاديمية", "intelligence": "المتابعة", "you": "الملف الشخصي"]
            let arabic = app.launchArguments.contains("(ar)")
            return app.dockButton((arabic ? ar : fr)[id] ?? id)
        }
        return app.buttons.matching(identifier: "vekaid.dock.\(id)").firstMatch
    }

    private func centre(_ element: XCUIElement) -> XCUICoordinate {
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    }

    private func waitSelected(_ element: XCUIElement, _ message: String) {
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 6), .completed, message)
    }

    @MainActor
    func testDraggingAcrossTheDockSelectsWhereTheFingerIsReleased() {
        let app = launch(language: "fr", locale: "fr_FR")
        let home = item(app, "home"), academy = item(app, "academy"), you = item(app, "you")
        XCTAssertTrue(home.waitForExistence(timeout: 12))
        waitSelected(home, "Accueil est actif au lancement")

        // Press on Accueil, slide across Travail, release on Academy: Academy opens.
        centre(home).press(forDuration: 0.1, thenDragTo: centre(academy), withVelocity: .slow, thenHoldForDuration: 0.1)
        waitSelected(academy, "Le relâchement sur Academy sélectionne Academy")
        XCTAssertFalse(home.isSelected)

        // A drag beyond the last item still lands on it (the capsule is held inside the dock).
        let beyond = you.coordinate(withNormalizedOffset: CGVector(dx: 1.6, dy: 0.5))
        centre(academy).press(forDuration: 0.1, thenDragTo: beyond, withVelocity: .slow, thenHoldForDuration: 0.1)
        waitSelected(you, "Au-delà du dernier élément, le dernier élément est choisi")

        // A vertical swipe that starts on the dock is not a dock drag: selection unchanged.
        let up = home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -4))
        centre(home).press(forDuration: 0.05, thenDragTo: up)
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
        XCTAssertTrue(you.isSelected, "Un geste vertical ne change pas de section")
        XCTAssertFalse(home.isSelected)

        // Simple taps remain the accessible alternative.
        home.tapDock()
        waitSelected(home, "Le toucher simple reste disponible")
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 8))
        let summary = app.staticTexts["native-today-local-summary"].firstMatch
        app.reveal(summary, attempts: 8)
        XCTAssertTrue(summary.waitForExistence(timeout: 8))
        XCTAssertTrue(app.isClearOfDock(summary))
    }

    @MainActor
    func testRightToLeftDockFollowsTheVisualOrder() {
        let app = launch(language: "ar", locale: "ar_SA")
        let home = item(app, "home"), work = item(app, "work"), you = item(app, "you")
        XCTAssertTrue(home.waitForExistence(timeout: 12))
        XCTAssertGreaterThan(home.frame.midX, you.frame.midX, "En arabe, Accueil est à droite")
        XCTAssertGreaterThan(home.frame.midX, work.frame.midX)
        centre(home).press(forDuration: 0.1, thenDragTo: centre(work), withVelocity: .slow, thenHoldForDuration: 0.1)
        waitSelected(work, "Le glisser vers la gauche sélectionne l'élément suivant en arabe")
    }
}
