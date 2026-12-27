import XCTest

final class NativeCodeIntelligenceJourneyTests: XCTestCase {
    @MainActor
    func testHomeExplainsPurposeAndOpensCodeExample() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        XCTAssertTrue(app.staticTexts["native-product-purpose"].waitForExistence(timeout: 12))
        let route = app.buttons["native-home-open-code"]
        app.reveal(route, attempts: 8)
        XCTAssertTrue(route.isHittable)
        route.tap()
        XCTAssertTrue(app.navigationBars["Code Intelligence"].waitForExistence(timeout: 8))
        let example = app.buttons["native-code-example"]
        app.reveal(example, attempts: 4)
        XCTAssertTrue(example.isHittable)
        example.tap()
        let analyze = app.buttons["native-code-analyze"]
        app.reveal(analyze, attempts: 4)
        XCTAssertTrue(analyze.isHittable)
        analyze.tap()
        let result = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "2/2")).firstMatch
        app.reveal(result, attempts: 4)
        XCTAssertTrue(result.exists)
    }

    @MainActor
    func testCodeIntelligenceOpensOfflineLocalAnalyzer() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.dockButton("Veille")
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tapDock()
        let route = app.descendants(matching: .any)["intelligence-route-code"].firstMatch
        app.reveal(route, attempts: 4)
        XCTAssertTrue(route.waitForExistence(timeout: 8))
        route.tap()
        XCTAssertTrue(app.navigationBars["Code Intelligence"].waitForExistence(timeout: 8))
        let button = app.buttons["native-code-analyze"]
        XCTAssertTrue(button.waitForExistence(timeout: 8))
        button.tap()
        XCTAssertTrue(app.staticTexts["Colle un extrait de code."].waitForExistence(timeout: 8))
    }
}
