import XCTest

final class NativeReadingModeJourneyTests: XCTestCase {
    @MainActor
    func testSimplifiedReadingIsLocalizedPersistsAndCanBeReset() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        func openReadingSetting() -> XCUIElement {
            let profile = app.tabBars.buttons["Profil"]
            XCTAssertTrue(profile.waitForExistence(timeout: 12))
            profile.tap()
            let toggle = app.switches["native-simplified-reading"]
            for _ in 0..<4 where !toggle.isHittable { app.swipeUp() }
            XCTAssertTrue(toggle.isHittable)
            XCTAssertEqual(toggle.label, "Lecture simplifiée")
            return toggle
        }
        app.launch()
        let initial = openReadingSetting()
        if initial.value as? String == "0" { initial.tap() }
        XCTAssertEqual(initial.value as? String, "1")
        app.terminate()
        app.launch()
        let restored = openReadingSetting()
        XCTAssertEqual(restored.value as? String, "1")
        let reset = app.buttons["native-reset-accessibility"]
        for _ in 0..<3 where !reset.isHittable { app.swipeUp() }
        XCTAssertTrue(reset.isHittable)
        reset.tap()
        XCTAssertEqual(restored.value as? String, "0")
    }
}
