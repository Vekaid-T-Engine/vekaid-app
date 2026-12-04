import XCTest

final class NativeLocalizedProfileJourneyTests: XCTestCase {
    @MainActor
    func testChineseProfileExplainsLocalStorageWithoutRequestingAccount() {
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
        let profile = app.staticTexts["本地个人资料"].firstMatch
        XCTAssertTrue(profile.waitForExistence(timeout: 8))
        profile.tap()
        XCTAssertTrue(app.navigationBars["本地个人资料"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["此资料仅保存在本机，不是账户。"].exists)
        XCTAssertTrue(app.textFields["native-profile-display-name"].exists)
        XCTAssertTrue(app.textFields["native-profile-work-goal"].exists)
    }
}
