import XCTest

final class NativeOnboardingJourneyTests: XCTestCase {
    @MainActor
    func testValueBeforeAnyQuestionAndOptionalBackSkip() {
        let app = onboardingApp()
        app.launch()
        let welcome = app.staticTexts["native-onboarding-welcome"]
        XCTAssertTrue(welcome.waitForExistence(timeout: 12))
        XCTAssertTrue(app.buttons["native-onboarding-explore"].exists)
        XCTAssertFalse(app.textFields.firstMatch.exists)
        XCTAssertFalse(app.secureTextFields.firstMatch.exists)
        XCTAssertEqual(app.state, .runningForeground)
        let overview = XCTAttachment(screenshot: app.screenshot())
        overview.name = "22-Onboarding-Premiere-Ouverture"
        overview.lifetime = .keepAlways
        add(overview)
        let choose = app.buttons["native-onboarding-choose"]
        tap(choose, in: app)
        let question = app.staticTexts["native-onboarding-goal-question"]
        XCTAssertTrue(question.waitForExistence(timeout: 8))
        tap(app.buttons["native-onboarding-back"], in: app)
        XCTAssertTrue(welcome.waitForExistence(timeout: 8))
        tap(choose, in: app)
        tap(app.buttons["native-onboarding-skip"], in: app)
        XCTAssertTrue(app.tabBars.buttons["Accueil"].waitForExistence(timeout: 12))
        XCTAssertFalse(question.exists)
    }

    @MainActor
    func testGuestCanOpenAcademyWithARealCybersecurityFocus() {
        let app = onboardingApp()
        app.launch()
        tap(app.buttons["native-onboarding-choose"], in: app)
        tap(app.buttons["native-onboarding-goal-1"], in: app)
        XCTAssertTrue(app.tabBars.buttons["Académie"].waitForExistence(timeout: 12))
        let clear = app.buttons["academy-onboarding-clear-focus"]
        tap(clear, in: app)
        XCTAssertFalse(clear.exists)
    }

    @MainActor
    private func onboardingApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "NO"
        ]
        continueAfterFailure = false
        return app
    }

    @MainActor
    private func tap(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.waitForExistence(timeout: 8))
        element.tap()
    }
}
