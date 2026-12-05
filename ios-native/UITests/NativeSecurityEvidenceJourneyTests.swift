import XCTest

final class NativeSecurityEvidenceJourneyTests: XCTestCase {
    @MainActor
    func testSecurityCenterShowsHistoricalRunFailureWithoutRunningScan() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.tabBars.buttons["Veille"]
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tap()
        let route = app.descendants(matching: .any)["intelligence-route-security"].firstMatch
        for _ in 0..<4 where !route.isHittable { app.swipeUp() }
        XCTAssertTrue(route.waitForExistence(timeout: 8))
        route.tap()
        XCTAssertTrue(app.navigationBars["Centre de sécurité"].waitForExistence(timeout: 8))
        let outcome = app.staticTexts["native-security-workflow-outcome"]
        XCTAssertTrue(outcome.waitForExistence(timeout: 8))
        XCTAssertTrue(outcome.label.contains("code 2"))
        let report = app.descendants(matching: .any)["native-security-link-reference"].firstMatch
        for _ in 0..<4 where !report.isHittable { app.swipeUp() }
        XCTAssertTrue(report.exists)
    }

    @MainActor
    func testSecurityCenterUsesSimplifiedChineseForAuditAndItsLimitations() {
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
        let route = app.descendants(matching: .any)["intelligence-route-security"].firstMatch
        for _ in 0..<4 where !route.isHittable { app.swipeUp() }
        XCTAssertTrue(route.isHittable)
        route.tap()
        XCTAssertTrue(app.navigationBars["安全中心"].waitForExistence(timeout: 8))
        let outcome = app.staticTexts["native-security-workflow-outcome"]
        XCTAssertTrue(outcome.waitForExistence(timeout: 8))
        XCTAssertTrue(outcome.label.contains("退出代码 2"))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "SecurityCenter-SimplifiedChinese"
        shot.lifetime = .keepAlways
        add(shot)
        let report = app.descendants(matching: .any)["native-security-link-reference"].firstMatch
        for _ in 0..<4 where !report.isHittable { app.swipeUp() }
        XCTAssertTrue(report.isHittable)
        XCTAssertTrue(report.label.contains("原始报告"))
    }
}
