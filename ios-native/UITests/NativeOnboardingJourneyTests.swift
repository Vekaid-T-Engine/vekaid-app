import XCTest

final class NativeOnboardingJourneyTests: XCTestCase {
    @MainActor
    func testValueBeforeAnyQuestionAndOptionalBackSkip() {
        let app = onboardingApp()
        app.launchArguments += ["-vekaid.native.entryChoice.v1", "NO"]
        app.launch()
        let guest = app.buttons["native-signin-guest"]
        XCTAssertTrue(guest.waitForExistence(timeout: 20))
        let entry = XCTAttachment(screenshot: app.screenshot())
        entry.name = "Connexion"
        entry.lifetime = .keepAlways
        add(entry)
        tap(guest, in: app)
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
        XCTAssertTrue(app.dockButton("Accueil").waitForExistence(timeout: 12))
        XCTAssertFalse(question.exists)
    }

    @MainActor
    func testGuestCanOpenAcademyWithARealCybersecurityFocus() {
        let app = onboardingApp()
        app.launch()
        tap(app.buttons["native-onboarding-choose"], in: app)
        tap(app.buttons["native-onboarding-goal-1"], in: app)
        XCTAssertTrue(app.dockButton("Académie").waitForExistence(timeout: 12))
        let clear = app.buttons["academy-onboarding-clear-focus"]
        tap(clear, in: app)
        XCTAssertFalse(clear.exists)
    }

    @MainActor
    func testContextualTourUsesRealMissionRouteAndCanBeSkippedAndReplayed() {
        let app = onboardingApp()
        app.launch()
        tap(app.buttons["native-onboarding-explore"], in: app)
        let missionTip = app.descendants(matching: .any)["native-walkthrough-missions"].firstMatch
        XCTAssertTrue(missionTip.waitForExistence(timeout: 12))
        tap(app.buttons["native-home-open-missions"], in: app)
        tap(app.dockButton("Accueil"), in: app)
        let academyTip = app.descendants(matching: .any)["native-walkthrough-academy"].firstMatch
        app.reveal(academyTip, attempts: 6)
        XCTAssertTrue(academyTip.exists)
        tap(app.buttons["native-walkthrough-skip"], in: app)
        XCTAssertFalse(academyTip.exists)
        tap(app.dockButton("Profil"), in: app)
        tap(app.buttons["native-profile-replay-walkthrough"], in: app)
        app.reveal(missionTip, attempts: 6)
        XCTAssertTrue(missionTip.waitForExistence(timeout: 12))
    }

    @MainActor
    func testReturningUserCanDiscoverPurposeAndOpenRealCodeTool() {
        let app = onboardingApp()
        app.launchArguments = app.launchArguments.map { $0 == "NO" ? "YES" : $0 }
        app.launch()
        XCTAssertTrue(app.staticTexts["native-product-purpose"].waitForExistence(timeout: 12))
        tap(app.buttons["native-product-guide-open"], in: app)
        tap(app.buttons["native-product-guide-code"], in: app)
        XCTAssertTrue(app.navigationBars["Code Intelligence"].waitForExistence(timeout: 8))
        tap(app.buttons["native-code-example"], in: app)
        tap(app.buttons["native-code-analyze"], in: app)
        let result = app.staticTexts["native-code-results"]
        app.reveal(result, attempts: 6)
        XCTAssertTrue(result.waitForExistence(timeout: 8))
        XCTAssertTrue(app.isClearOfDock(result))
        XCTAssertTrue(app.staticTexts["native-code-result-line-1"].waitForExistence(timeout: 8))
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
        app.reveal(element, attempts: 4)
        XCTAssertTrue(element.waitForExistence(timeout: 8))
        element.tap()
    }
}
