import XCTest

/// Before/after evidence for the professional refinement lots (owner mandate, 8 December 2026).
/// Each capture is taken in a fixed state: French unless stated, motion reduced, onboarding done,
/// no account. The same test runs before and after a visual change, so the pairs are comparable.
/// These are Simulator captures: they prove neither the device rendering nor the gestures.
final class NativeRefinementEvidenceTests: XCTestCase {
    private func launch(_ extra: [String] = [], language: String = "fr", locale: String = "fr_FR") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(\(language))", "-AppleLocale", locale,
            "-vekaid.native.academy.locale.v1", language,
            "-vekaid.native.reduceMotion.v1", "YES"
        ] + extra
        continueAfterFailure = false
        app.launch()
        return app
    }

    @MainActor
    private func capture(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// One short drag, the same distance every run: shows what follows the first screen.
    @MainActor
    private func dragOnce(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.30))
        start.press(forDuration: 0.05, thenDragTo: end)
        RunLoop.current.run(until: Date().addingTimeInterval(0.8))
    }

    @MainActor
    func testHomeBelowTheFirstScreen() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        dragOnce(app)
        capture(app, "25-Accueil-Milieu")
        dragOnce(app)
        capture(app, "26-Accueil-Fin")
    }

    @MainActor
    func testAcademyWhileScrolling() {
        let app = launch()
        let academy = app.dockButton("Académie")
        XCTAssertTrue(academy.waitForExistence(timeout: 12))
        academy.tapDock()
        XCTAssertTrue(app.staticTexts["Parcours certifications"].waitForExistence(timeout: 12))
        // The physical review saw the title and the content apparently overlapping while scrolling.
        dragOnce(app)
        capture(app, "27-Academie-Defilement")
    }

    @MainActor
    func testStudioOverview() {
        let app = launch()
        let work = app.dockButton("Travail")
        XCTAssertTrue(work.waitForExistence(timeout: 12))
        work.tapDock()
        let studio = app.descendants(matching: .any)["native-work-studio-open"].firstMatch
        app.reveal(studio, attempts: 4)
        XCTAssertTrue(studio.waitForExistence(timeout: 8))
        studio.tap()
        XCTAssertTrue(app.navigationBars["Studio"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.descendants(matching: .any)["native-studio-kind-image"].firstMatch.waitForExistence(timeout: 8))
        capture(app, "23-Studio")
    }

    @MainActor
    func testHomeInArabic() {
        let app = launch(language: "ar", locale: "ar_SA")
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        capture(app, "28-Accueil-Arabe")
    }

    @MainActor
    func testHomeWithAccessibilityText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        capture(app, "29-Accueil-Texte-Accessible")
    }

    /// Veille under an English interface: an article without translation says it is in French.
    @MainActor
    func testBriefingInEnglishShowsOriginalLanguage() {
        let app = launch(language: "en", locale: "en_US")
        let intel = app.dockButton("Intel")
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tapDock()
        let briefing = app.descendants(matching: .any)["intelligence-route-briefing"].firstMatch
        XCTAssertTrue(briefing.waitForExistence(timeout: 12))
        app.reveal(briefing, attempts: 6)
        XCTAssertTrue(briefing.isHittable)
        briefing.tap()
        let reload = app.buttons["native-briefing-reload"].firstMatch
        XCTAssertTrue(reload.waitForExistence(timeout: 12))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: reload)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 20), .completed)
        XCTAssertTrue(reload.label.localizedStandardContains("Reload"))
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        capture(app, "30-Veille-Anglais")
    }

    /// iPhone in French, VEKAID set to English: Veille follows the app's language (build 26 review).
    @MainActor
    func testBriefingFollowsTheAppLanguageNotOnlyTheSystem() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "en",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.dockButton("Intel")
        XCTAssertTrue(intel.waitForExistence(timeout: 12), "Interface in English")
        intel.tapDock()
        let briefing = app.descendants(matching: .any)["intelligence-route-briefing"].firstMatch
        XCTAssertTrue(briefing.waitForExistence(timeout: 12))
        briefing.tap()
        XCTAssertTrue(app.buttons["Reload"].waitForExistence(timeout: 12), "Veille controls follow the app language")
        XCTAssertFalse(app.buttons["Recharger"].exists, "No French control under an English interface")
        capture(app, "31-Veille-Langue-App")
    }
}
