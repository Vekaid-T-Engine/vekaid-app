import XCTest

final class NativeReleaseLocaleJourneyTests: XCTestCase {
    @MainActor
    func testGermanStudioAndReleasePreserveRealRoutes() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
            "-vekaid.native.academy.locale.v1", "de",
            "-vekaid.native.reduceMotion.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let studio = app.descendants(matching: .any)["native-work-studio-open"].firstMatch
        let work = app.dockButton("Arbeit")
        XCTAssertTrue(work.waitForExistence(timeout: 12))
        work.tapDock()
        XCTAssertTrue(studio.waitForExistence(timeout: 8))
        studio.tap()
        XCTAssertTrue(app.navigationBars["Studio"].waitForExistence(timeout: 8))
        // Commercial app (owner decision, 7 December): the voice card is kept in German and opens
        // the user's own voice projects (client card identifier), not the owner's catalogue, which
        // stays in Internal/NativeReleaseLocaleInternalJourneyTests.swift.
        XCTAssertTrue(app.staticTexts["Stimme und Audio"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.descendants(matching: .any)["native-studio-kind-voice"].firstMatch.exists)
        let release = app.staticTexts["Release & Discover"]
        app.reveal(release, attempts: 3)
        XCTAssertTrue(release.isHittable)
        release.tap()
        XCTAssertTrue(app.navigationBars["Release & Discover"].waitForExistence(timeout: 8))
        let importer = app.buttons["Checkliste aus dem Web importieren"]
        XCTAssertTrue(importer.waitForExistence(timeout: 8))
        let build = app.switches["release-check-build"]
        XCTAssertTrue(build.waitForExistence(timeout: 8))
        XCTAssertTrue(build.label.contains("Build und Tests"))
    }
}
