import Foundation
import XCTest

final class NativeWorkspaceDeletionJourneyTests: XCTestCase {
    @MainActor
    func testChineseSecondBrainCanCancelAndConfirmDeletionThenRelaunch() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        let name = "UITest-" + String(UUID().uuidString.prefix(8))

        @MainActor
        func openWorkspace() {
            let profile = app.tabBars.buttons["个人资料"]
            XCTAssertTrue(profile.waitForExistence(timeout: 12))
            profile.tap()
            let workspace = app.staticTexts["工作区与数据迁移"].firstMatch
            for _ in 0..<4 where !workspace.isHittable { app.swipeUp() }
            XCTAssertTrue(workspace.isHittable)
            workspace.tap()
            XCTAssertTrue(app.navigationBars["Workspace"].waitForExistence(timeout: 8))
            XCTAssertTrue(app.buttons["native-workspace-import"].waitForExistence(timeout: 8))
        }

        app.launch()
        openWorkspace()
        let add = app.staticTexts["添加条目"].firstMatch
        for _ in 0..<3 where !add.isHittable { app.swipeUp() }
        XCTAssertTrue(add.isHittable)
        add.tap()
        let title = app.textFields["标题"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        title.tap()
        title.typeText(name)
        app.buttons["保存"].tap()

        let row = app.staticTexts[name].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        for _ in 0..<3 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.isHittable)
        row.tap()
        let remove = app.buttons["native-workspace-delete"]
        for _ in 0..<3 where !remove.isHittable { app.swipeUp() }
        XCTAssertTrue(remove.isHittable)
        remove.tap()
        let confirmation = app.alerts.firstMatch
        XCTAssertTrue(confirmation.waitForExistence(timeout: 8))
        XCTAssertTrue(confirmation.staticTexts[name].exists)
        confirmation.buttons["取消"].tap()
        XCTAssertTrue(remove.isHittable)
        XCTAssertTrue(app.textFields["标题"].exists)

        remove.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 8))
        confirmation.buttons["删除条目"].tap()
        XCTAssertTrue(app.navigationBars["Workspace"].waitForExistence(timeout: 8))
        XCTAssertFalse(row.exists)

        app.terminate()
        app.launch()
        openWorkspace()
        for _ in 0..<3 where !add.isHittable { app.swipeUp() }
        XCTAssertTrue(add.isHittable)
        XCTAssertFalse(row.exists)
    }
}
