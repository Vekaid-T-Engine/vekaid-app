import XCTest

final class NativePublicPlaybookJourneyTests: XCTestCase {
    @MainActor
    func testChineseSearchOpensLocalizedPublicPlaybookWithFrenchSourceDisclosure() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.internalSpace.v1", "YES",
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let search = app.buttons["native-hero-search"]
        XCTAssertTrue(search.waitForExistence(timeout: 12))
        search.tap()
        let query = app.textFields["native-command-query"]
        XCTAssertTrue(query.waitForExistence(timeout: 6))
        query.tap()
        query.typeWhenFocused("playbook")
        let playbook = app.buttons["native-command-playbook"]
        XCTAssertTrue(playbook.waitForExistence(timeout: 8))
        XCTAssertEqual(playbook.label, "离线公开指南")
        playbook.tap()
        XCTAssertTrue(app.navigationBars["离线公开指南"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["公开摘要保留法语原文，不包含非公开文件。"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Doctrine et règles de décision"].exists)
    }
}
