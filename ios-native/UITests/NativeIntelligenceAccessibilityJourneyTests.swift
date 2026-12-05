import XCTest

final class NativeIntelligenceAccessibilityJourneyTests: XCTestCase {
    @MainActor
    func testChineseAvailabilityRouteUsesLargeHitTargetAndHistoricalDisclosure() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN",
            "-vekaid.native.academy.locale.v1", "zh-Hans",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.largerTouchTargets.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.tabBars.buttons["情报"]
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tap()
        let route = app.descendants(matching: .any)["intelligence-route-availability"].firstMatch
        for _ in 0..<4 where !route.isHittable { app.swipeUp() }
        XCTAssertTrue(route.isHittable)
        XCTAssertGreaterThanOrEqual(route.frame.height, 56)
        XCTAssertTrue(route.label.contains("AI 服务可用性"))
        route.tap()
        XCTAssertTrue(app.navigationBars["AI 服务可用性"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "未查询实时配额")).firstMatch.exists)
        let importer = app.buttons["manual-availability-import"]
        XCTAssertTrue(importer.waitForExistence(timeout: 8))
        XCTAssertEqual(importer.label, "从网页版导入可用性报告")
    }
}
