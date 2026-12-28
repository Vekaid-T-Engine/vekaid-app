import XCTest

final class NativeVekCompanionEvidenceTests: XCTestCase {
    @MainActor
    func testVekProfileAndFiveDestinations() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        func capture(_ name: String) {
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
        }
        // A fresh device asks for a real entry choice before the returning-user home.
        let guest = app.buttons["native-signin-guest"]
        if guest.waitForExistence(timeout: 4) {
            app.reveal(guest, attempts: 4)
            guest.tap()
        }
        XCTAssertTrue(app.buttons["native-hero-search"].waitForExistence(timeout: 25))
        capture("Accueil")
        let developer = app.buttons["native-for-you-choose-developer"]
        app.reveal(developer, attempts: 5)
        XCTAssertTrue(app.isClearOfDock(developer))
        capture("Profils")
        developer.tap()
        let chosen = app.staticTexts["native-for-you-title"]
        XCTAssertTrue(chosen.waitForExistence(timeout: 8))
        app.reveal(chosen, attempts: 4)
        XCTAssertTrue(app.buttons["native-profile-primary-developer"].exists)
        capture("Projet")
        for title in ["Travail", "Académie", "Veille", "Profil", "Accueil"] {
            let tab = app.dockButton(title)
            tab.tapDock()
            let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: tab)
            XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 10), .completed)
            capture("Navigation-" + title)
        }
        app.terminate()
        app.launch()
        XCTAssertTrue(chosen.waitForExistence(timeout: 20))
        capture("Retour")
    }

    @MainActor
    func testTodayCanScrollPastTheDecorativeCompanionWithMotionReduced() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        let quick = app.staticTexts["Accès rapide"].firstMatch
        app.reveal(quick, attempts: 4)
        XCTAssertTrue(quick.isHittable)
        XCTAssertFalse(app.buttons["Vek"].exists)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Vek-companion-today-fr-reduced-motion"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
