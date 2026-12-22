import XCTest

final class NativeVekCompanionEvidenceTests: XCTestCase {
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
