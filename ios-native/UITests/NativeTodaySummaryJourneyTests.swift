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
        XCTAssertTrue(app.navigationBars["Aujourd’hui"].waitForExistence(timeout: 12))
        let completed = app.descendants(matching: .any)["native-today-completed"].firstMatch
        for _ in 0..<4 where !completed.isHittable { app.swipeUp() }
        XCTAssertTrue(completed.isHittable)
        completed.tap()
        XCTAssertTrue(app.navigationBars["Travail"].waitForExistence(timeout: 8))
        let filter = app.descendants(matching: .any)["native-mission-filter"].firstMatch
        XCTAssertTrue(filter.waitForExistence(timeout: 8))
        XCTAssertTrue([filter.label, filter.value as? String ?? ""].contains { $0.localizedStandardContains("terminé") })
    }
}
