import XCTest

/// Original German Studio journey, assertions unchanged, run on the internal app since 7 December 2026 (with the internal-space opt-in): the
/// Studio catalogue cards ("Stimme und Audio" opens the owner's projects) exist only there.
final class NativeReleaseLocaleInternalJourneyTests: XCTestCase {
    @MainActor
    func testGermanStudioAndReleasePreserveRealRoutes() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(de)", "-AppleLocale", "de_DE",
            "-vekaid.native.academy.locale.v1", "de",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.internalSpace.v1", "YES"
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
        XCTAssertTrue(app.staticTexts["Stimme und Audio"].exists)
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
