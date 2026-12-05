import XCTest

final class NativeGuardianParityJourneyTests: XCTestCase {
    @MainActor
    func testChineseGuardianDisclosesPublicAuditsAndLocalReportWithoutStartingEither() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.tabBars.buttons["情报"]
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tap()
        let guardian = app.staticTexts["VEKAID Guardian"].firstMatch
        for _ in 0..<4 where !guardian.isHittable { app.swipeUp() }
        XCTAssertTrue(guardian.isHittable)
        guardian.tap()
        XCTAssertTrue(app.navigationBars["VEKAID Guardian"].waitForExistence(timeout: 8))
        let disclosure = app.staticTexts["guardian-disclosure"]
        XCTAssertTrue(disclosure.waitForExistence(timeout: 8))
        XCTAssertEqual(disclosure.label, "结果针对受测代码，并非 iPhone 的实时测量。")
        XCTAssertTrue(app.staticTexts["尚未查看任何审计。"].exists)
        XCTAssertEqual(app.buttons["guardian-refresh"].label, "刷新")
        let local = app.staticTexts["本地 Ollama 分析"].firstMatch
        for _ in 0..<4 where !local.isHittable { app.swipeUp() }
        XCTAssertTrue(local.isHittable)
        local.tap()
        let importButton = app.buttons["guardian-local-report-import"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 8))
        XCTAssertEqual(importButton.label, "导入 Ollama 报告")
        XCTAssertTrue(app.staticTexts["报告未经核实，仅在本机显示，不执行自动操作。"].exists)
    }
}
