import XCTest

final class NativeClaudeLocaleJourneyTests: XCTestCase {
    @MainActor
    func testChineseClaudeReportIsExplicitlyHistoricalAndReadOnly() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            // Claude reports and AI availability are internal tools (perimeter B) since 7 December.
            "-vekaid.native.internalSpace.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.dockButton("情报")
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tapDock()
        let route = app.descendants(matching: .any)["intelligence-route-claude"].firstMatch
        app.reveal(route, attempts: 4)
        XCTAssertTrue(route.isHittable)
        route.tap()
        XCTAssertTrue(app.navigationBars["Claude 会话"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["只读历史报告，不会连接 Claude，也不会发送命令。"].exists)
        XCTAssertTrue(app.staticTexts["尚未导入报告。"].exists)
        XCTAssertEqual(app.buttons["claude-observations-import"].label, "导入 Claude 报告")
    }
}
