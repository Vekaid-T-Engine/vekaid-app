import XCTest

final class NativeHomeCoverageJourneyTests: XCTestCase {
    @MainActor
    func testHomeShowsObservedSourcesAndOpensRealChecks() {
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
        let button = app.buttons["native-home-open-checks"]
        // Refinement lot 1 moved source coverage below the next action, the profile and the day:
        // more short drags to reach it. The assertions below are unchanged.
        app.reveal(button, attempts: 7)
        XCTAssertTrue(button.isHittable)
        let tally = app.descendants(matching: .any)["native-home-observed-sources"].firstMatch
        XCTAssertTrue(tally.waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "aucune activité en direct")).firstMatch.exists)
        button.tap()
        let live = app.descendants(matching: .any)["intelligence-route-live"].firstMatch
        XCTAssertTrue(live.waitForExistence(timeout: 8))
    }
}
