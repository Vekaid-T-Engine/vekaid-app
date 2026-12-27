import XCTest

final class NativeLiveLocaleJourneyTests: XCTestCase {
    @MainActor
    func testLiveShowsReadOnlyAndOfflinePathInChineseWithoutAnInvitation() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.dockButton("情报")
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tapDock()
        let live = app.descendants(matching: .any)["intelligence-route-live"].firstMatch
        XCTAssertTrue(live.waitForExistence(timeout: 8))
        live.tap()
        let status = app.staticTexts["native-live-status"]
        XCTAssertTrue(status.waitForExistence(timeout: 8))
        XCTAssertEqual(status.label, "未连接数据源")
        let pair = app.buttons["native-live-pair"]
        for _ in 0..<3 where !pair.exists { app.swipeUp() }
        XCTAssertTrue(pair.exists)
        XCTAssertFalse(pair.isEnabled)
        XCTAssertEqual(pair.label, "配对此设备")
        XCTAssertEqual(app.buttons["native-live-camera"].label, "用相机扫描二维码")
        let other = app.descendants(matching: .any)["native-live-other-pairing"].firstMatch
        app.reveal(other, attempts: 4)
        XCTAssertTrue(other.exists)
        other.tap()
        XCTAssertTrue(app.buttons["从照片读取二维码"].exists)
        let offline = app.descendants(matching: .any)["live-local-report"].firstMatch
        app.reveal(offline, attempts: 4)
        XCTAssertTrue(offline.isHittable)
        XCTAssertTrue(offline.label.contains("离线 Windows 报告"))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Live-no-invitation-zh-Hans"
        shot.lifetime = .keepAlways
        add(shot)
        offline.tap()
        XCTAssertTrue(app.navigationBars["Windows 报告"].waitForExistence(timeout: 8))
        let file = app.buttons["live-report-import"]
        XCTAssertTrue(file.waitForExistence(timeout: 8))
        XCTAssertEqual(file.label, "选择 JSON 文件")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "不会连接电脑")).firstMatch.exists)
    }
}
