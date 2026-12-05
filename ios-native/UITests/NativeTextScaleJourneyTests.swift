import XCTest

final class NativeTextScaleJourneyTests: XCTestCase {
    @MainActor
    func testTextSizePreferenceIsReachableAndCanBeRestored() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "YES",
            "-vekaid.native.onboarding.v1.completed", "YES"
        ]
        continueAfterFailure = false
        app.launch()
        let tab = app.tabBars.buttons["Profil"]
        XCTAssertTrue(tab.waitForExistence(timeout: 12))
        tab.tap()
        let selector = app.descendants(matching: .any)["native-text-scale"].firstMatch
        for _ in 0..<3 where !selector.isHittable { app.swipeUp() }
        XCTAssertTrue(selector.isHittable)
        selector.tap()
        let largest = app.buttons["Très grand"].firstMatch
        XCTAssertTrue(largest.waitForExistence(timeout: 6))
        largest.tap()
        XCTAssertTrue(selector.waitForExistence(timeout: 6))
        XCTAssertTrue([selector.label, selector.value as? String ?? ""].joined(separator: " ").contains("Très grand"))
        selector.tap()
        let system = app.buttons["Réglage iOS"].firstMatch
        XCTAssertTrue(system.waitForExistence(timeout: 6))
        system.tap()
        XCTAssertTrue([selector.label, selector.value as? String ?? ""].joined(separator: " ").contains("Réglage iOS"))

        let contrast = app.switches["native-high-contrast"]
        for _ in 0..<3 where !contrast.isHittable { app.swipeUp() }
        XCTAssertTrue(contrast.isHittable)
        XCTAssertEqual(contrast.label, "Contraste renforcé")
        XCTAssertLessThan(contrast.frame.width, selector.frame.width / 2,
                          "The accessibility element must identify the native switch, not the entire row.")
        let before = contrast.value as? String
        XCTAssertTrue(before == "0" || before == "1")
        contrast.tap()
        let next = before == "0" ? "1" : "0"
        let changed = NSPredicate(format: "value == %@", next)
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: changed, object: contrast)], timeout: 5), .completed)
        contrast.tap()
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", before ?? ""), object: contrast)], timeout: 5), .completed)
    }
}
