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
            // Claude reports and AI availability are internal tools (perimeter B) since 7 December.
            "-vekaid.native.internalSpace.v1", "YES",
            "-vekaid.native.largerTouchTargets.v1", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let intel = app.dockButton("情报")
        XCTAssertTrue(intel.waitForExistence(timeout: 12))
        intel.tapDock()
        let route = app.descendants(matching: .any)["intelligence-route-availability"].firstMatch
        app.reveal(route, attempts: 4)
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
