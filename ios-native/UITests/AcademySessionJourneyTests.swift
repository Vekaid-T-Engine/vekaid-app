import XCTest

final class AcademySessionJourneyTests: XCTestCase {
    @MainActor
    func testNetworkingPracticeContinuesAfterCorrectAndIncorrectAnswers() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-vekaid.native.onboarding.v1.completed", "YES",
            "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR",
            "-vekaid.native.academy.locale.v1", "fr",
            "-vekaid.native.reduceMotion.v1", "NO"
        ]
        continueAfterFailure = false
        app.launch()
        let academy = app.dockButton("Académie")
        XCTAssertTrue(academy.waitForExistence(timeout: 12))
        academy.tapDock()
        let practice = app.descendants(matching: .any)["academy-practice-networking"].firstMatch
        app.reveal(practice, attempts: 4)
        XCTAssertTrue(practice.waitForExistence(timeout: 12))
        XCTAssertTrue(practice.isHittable)
        practice.tap()
        let prompt = app.staticTexts["academy-question-prompt"]
        let progress = app.staticTexts["academy-question-progress"]
        XCTAssertTrue(progress.waitForExistence(timeout: 12))
        XCTAssertTrue(prompt.waitForExistence(timeout: 12))
        let first = prompt.label
        let correct = app.buttons["academy-answer-correct"]
        app.reveal(correct, attempts: 4)
        XCTAssertTrue(correct.waitForExistence(timeout: 12))
        XCTAssertTrue(correct.isHittable)
        correct.tap()
        let next = app.buttons["academy-session-next"]
        app.reveal(next, attempts: 4)
        XCTAssertTrue(next.waitForExistence(timeout: 12))
        XCTAssertTrue(next.isHittable)
        capture(app, "ACADEMY-Practice-First-Correct")
        next.tap()
        XCTAssertTrue(prompt.waitForExistence(timeout: 12))
        let secondChanged = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", first), object: prompt)
        XCTAssertEqual(XCTWaiter.wait(for: [secondChanged], timeout: 12), .completed)
        let second = prompt.label
        let incorrect = app.buttons["academy-answer-incorrect"]
        app.reveal(incorrect, attempts: 4)
        XCTAssertTrue(incorrect.waitForExistence(timeout: 12))
        XCTAssertTrue(incorrect.isHittable)
        incorrect.tap()
        app.reveal(next, attempts: 4)
        XCTAssertTrue(next.waitForExistence(timeout: 12))
        XCTAssertTrue(next.isHittable)
        capture(app, "ACADEMY-Practice-Second-Incorrect")
        next.tap()
        XCTAssertTrue(prompt.waitForExistence(timeout: 12))
        let thirdChanged = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", second), object: prompt)
        XCTAssertEqual(XCTWaiter.wait(for: [thirdChanged], timeout: 12), .completed)
        XCTAssertNotEqual(prompt.label, first)
        capture(app, "ACADEMY-Practice-Third-Question")
    }

    @MainActor
    private func capture(_ app: XCUIApplication, _ name: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }
}
