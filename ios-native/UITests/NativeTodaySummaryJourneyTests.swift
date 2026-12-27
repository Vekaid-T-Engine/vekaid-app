import XCTest

final class NativeTodaySummaryJourneyTests: XCTestCase {

    @MainActor
    func testReturningUserColdLaunchAndWorkGuideRemainReachable() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        XCTAssertEqual(app.state, .runningForeground)
        app.dockButton("Travail").tapDock()
        let guide = app.descendants(matching: .any)["native-work-guide"].firstMatch
        XCTAssertTrue(guide.waitForExistence(timeout: 8))
        app.reveal(guide, attempts: 4)
        XCTAssertTrue(guide.isHittable)
        guide.tap()
        XCTAssertTrue(app.navigationBars["Guide Travail"].waitForExistence(timeout: 8))
        let example = app.descendants(matching: .any)["native-work-guide-example"].firstMatch
        app.reveal(example, attempts: 6)
        XCTAssertTrue(example.exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.textFields["native-mission-new-title"].waitForExistence(timeout: 8))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        XCTAssertEqual(app.state, .runningForeground)
    }
    @MainActor
    func testTodayOpensCompletedMissionFilterFromLocalSummary() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        let completed = app.descendants(matching: .any)["native-today-completed"].firstMatch
        app.reveal(completed, attempts: 4)
        XCTAssertTrue(completed.isHittable)
        completed.tap()
        XCTAssertTrue(app.navigationBars["Travail"].waitForExistence(timeout: 8))
        let filter = app.descendants(matching: .any)["native-mission-filter"].firstMatch
        XCTAssertTrue(filter.waitForExistence(timeout: 8))
        XCTAssertTrue([filter.label, filter.value as? String ?? ""].contains { $0.localizedStandardContains("terminé") })
        let active = app.buttons["native-mission-filter-active"]
        XCTAssertTrue(active.waitForExistence(timeout: 8))
        app.reveal(active, attempts: 4)
        XCTAssertTrue(active.isHittable)
        active.tap()
        XCTAssertTrue(active.isSelected)
        XCTAssertFalse(app.buttons["native-mission-filter-done"].isSelected)
    }

    @MainActor
    func testNativeMissionStatusChangesDirectlyAndCanBeReversed() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        XCTAssertTrue(app.staticTexts["native-product-home"].waitForExistence(timeout: 12))
        let work = app.buttons["vekaid.dock.work"]
        XCTAssertTrue(work.waitForExistence(timeout: 8))
        work.tap()
        let field = app.textFields["native-mission-new-title"]
        app.reveal(field, attempts: 4)
        XCTAssertTrue(field.isHittable)
        let title = "UX native " + String(UUID().uuidString.prefix(8))
        field.tap()
        field.typeWhenFocused(title)
        let add = app.buttons["native-mission-new-save"]
        app.reveal(add, attempts: 3)
        XCTAssertTrue(add.isEnabled)
        add.tap()
        let filter = app.buttons["native-mission-filter-all"]
        app.reveal(filter, attempts: 5)
        XCTAssertTrue(filter.isHittable)
        filter.tap()
        let status = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND value == %@", "native-mission-status-", title)).firstMatch
        app.reveal(status, attempts: 8)
        XCTAssertTrue(status.isHittable)
        XCTAssertFalse(status.isSelected)
        let before = XCTAttachment(screenshot: app.screenshot())
        before.name = "UX-mission-active"
        before.lifetime = .keepAlways
        self.add(before)
        status.tap()
        XCTAssertTrue(status.isSelected)
        let after = XCTAttachment(screenshot: app.screenshot())
        after.name = "UX-mission-completed"
        after.lifetime = .keepAlways
        self.add(after)
        app.reveal(status, attempts: 6)
        XCTAssertTrue(status.isHittable)
        status.tap()
        XCTAssertFalse(status.isSelected)
        app.terminate()
        app.launch()
        XCTAssertTrue(work.waitForExistence(timeout: 12))
        work.tap()
        app.reveal(status, attempts: 8)
        XCTAssertTrue(status.exists)
        XCTAssertFalse(status.isSelected)
    }
}
