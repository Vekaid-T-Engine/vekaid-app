import XCTest

final class NativeTodaySummaryJourneyTests: XCTestCase {
    @MainActor
    func testTodayOpensCompletedMissionFilterFromLocalSummary() {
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
        let completed = app.descendants(matching: .any)["native-today-completed"].firstMatch
        app.reveal(completed, attempts: 4)
        XCTAssertTrue(completed.isHittable)
        completed.tap()
        XCTAssertTrue(app.navigationBars["Travail"].waitForExistence(timeout: 8))
        let filter = app.descendants(matching: .any)["native-mission-filter"].firstMatch
        XCTAssertTrue(filter.waitForExistence(timeout: 8))
        XCTAssertTrue([filter.label, filter.value as? String ?? ""].contains { $0.localizedStandardContains("terminé") })
        let active = app.buttons["native-mission-filter-active"]
        XCTAssertTrue(active.waitForExistence(timeout: 8))
        app.reveal(active, attempts: 4)
        XCTAssertTrue(active.isHittable)
        active.tap()
        XCTAssertTrue(active.isSelected)
        XCTAssertFalse(app.buttons["native-mission-filter-done"].isSelected)
    }
}
