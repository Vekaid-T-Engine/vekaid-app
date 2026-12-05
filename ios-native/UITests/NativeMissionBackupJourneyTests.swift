import XCTest

final class NativeMissionBackupJourneyTests: XCTestCase {
    @MainActor
    func testMissionBackupScreenOpensInSimplifiedChinese() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let tab = app.tabBars.buttons["工作"]
        XCTAssertTrue(tab.waitForExistence(timeout: 12))
        tab.tap()
        let link = app.staticTexts["导入网页版任务"]
        for _ in 0..<4 where !link.isHittable { app.swipeUp() }
        XCTAssertTrue(link.waitForExistence(timeout: 8))
        link.tap()
        XCTAssertTrue(app.navigationBars["导入网页版任务"].waitForExistence(timeout: 8))
        let picker = app.buttons["native-mission-select-backup"]
        XCTAssertTrue(picker.waitForExistence(timeout: 8))
        XCTAssertEqual(picker.label, "选择 JSON 文件")
        XCTAssertTrue(app.buttons["native-mission-export"].exists)
    }
}
