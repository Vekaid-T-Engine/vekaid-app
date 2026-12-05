import XCTest

final class NativeAcademyMigrationJourneyTests: XCTestCase {
    @MainActor
    func testChineseAcademyCanReachTheAdditiveImportWithoutTraversingAllLessons() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let tab = app.tabBars.buttons["学院"]
        XCTAssertTrue(tab.waitForExistence(timeout: 12))
        tab.tap()
        let section = app.staticTexts["学院备份"].firstMatch
        for _ in 0..<3 where !section.isHittable { app.swipeUp() }
        XCTAssertTrue(section.isHittable)
        section.tap()
        let action = app.buttons["academy-import-progress"]
        for _ in 0..<3 where !action.isHittable { app.swipeUp() }
        XCTAssertTrue(action.isHittable)
        XCTAssertEqual(action.label, "导入学习进度")
        let export = app.buttons["academy-export-progress"]
        XCTAssertTrue(export.waitForExistence(timeout: 8))
        XCTAssertTrue(export.isEnabled)
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "仅添加")).firstMatch.exists)
    }
}
