import XCTest

final class NativeGitHubAvailabilityJourneyTests: XCTestCase {
    @MainActor
    func testUnconfiguredSimulatorExplainsUnavailableGitHubInChinese() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let profileTab = app.tabBars.buttons["个人资料"]
        XCTAssertTrue(profileTab.waitForExistence(timeout: 12))
        profileTab.tap()
        let provider = app.staticTexts["GitHub 身份"].firstMatch
        XCTAssertTrue(provider.waitForExistence(timeout: 8))
        provider.tap()
        let unavailable = app.descendants(matching: .any)["github-auth-no-config"].firstMatch
        XCTAssertTrue(unavailable.waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["尚未配置有效的 GitHub 客户端，未连接任何账户。"].exists)
        XCTAssertFalse(app.buttons["开始登录 GitHub"].exists)
    }
}
