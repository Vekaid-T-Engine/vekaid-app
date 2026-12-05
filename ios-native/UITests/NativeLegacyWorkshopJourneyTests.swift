import XCTest

final class NativeLegacyWorkshopJourneyTests: XCTestCase {
    @MainActor
    func testWorkshopOpensAndUsesTheOriginalMiniLab() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.tabBars.buttons["Veille"]
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tap()
        let route = app.descendants(matching: .any)["intelligence-route-workshop"].firstMatch
        for _ in 0..<4 where !route.isHittable { app.swipeUp() }
        XCTAssertTrue(route.isHittable)
        route.tap()
        XCTAssertTrue(app.navigationBars["Atelier historique"].waitForExistence(timeout: 8))
        let answer = app.buttons["native-workshop-answer-0-0"]
        XCTAssertTrue(answer.waitForExistence(timeout: 8))
        answer.tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Un commit référence un arbre")).firstMatch.waitForExistence(timeout: 8))
    }
}
