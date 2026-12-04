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
    @MainActor
    func testChineseWorkspaceUsesLocalizedStorageAndEditorControls() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let tab = app.tabBars.buttons["个人资料"]
        XCTAssertTrue(tab.waitForExistence(timeout: 12))
        tab.tap()
        let migration = app.staticTexts["工作区与数据迁移"].firstMatch
        for _ in 0..<4 where !migration.isHittable { app.swipeUp() }
        XCTAssertTrue(migration.isHittable)
        migration.tap()
        XCTAssertTrue(app.navigationBars["Workspace"].waitForExistence(timeout: 8))
        let backup = app.buttons["native-workspace-import"]
        XCTAssertTrue(backup.waitForExistence(timeout: 8))
        XCTAssertEqual(backup.label, "导入 Workspace 备份")
        XCTAssertTrue(app.staticTexts["本地存储"].exists)
        let add = app.staticTexts["添加条目"].firstMatch
        for _ in 0..<3 where !add.isHittable { app.swipeUp() }
        XCTAssertTrue(add.isHittable)
        add.tap()
        XCTAssertTrue(app.navigationBars["新建条目"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.textFields["标题"].exists)
        XCTAssertTrue(app.buttons["保存"].exists)
        XCTAssertFalse(app.buttons["保存"].isEnabled)
    }

}
