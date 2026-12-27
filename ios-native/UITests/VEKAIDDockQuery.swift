import XCTest

extension XCUIElement {
    /// The floating VEKAID dock replaced the hidden system tab bar: query its real buttons by label.
    func dockButton(_ title: String) -> XCUIElement {
        if #available(iOS 26.0, *) {
            return tabBars.buttons.matching(NSPredicate(format: "label == %@ OR identifier == %@", title, title)).firstMatch
        }
        return buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@", "vekaid.dock.", title)).firstMatch
    }

    /// Taps a dock button where a finger would. The dock floats over scrolling content and the
    /// hidden system tab bar; XCUITest's accessibility hit test can resolve the button's centre to
    /// what lies underneath and then fail with "scroll to visible", although a real touch reaches
    /// the dock (runs 47742484502 and 47754807810, dock visible and no keyboard on the videos).
    /// Each test still asserts the screen that the tap must open.
    func tapDock() {
        XCTAssertTrue(waitForExistence(timeout: 12), "Bouton du dock absent : \(self)")
        coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// Types `text` once this field owns the keyboard and the software keyboard has finished
    /// rising, as a person does. Failure videos of run 47742484502 show keystrokes synthesized
    /// while the keyboard was still animating in: only the first one or two characters landed
    /// ("d" for "dp700", "RT" for "RTL …"). The assertions that follow are unchanged.
    func typeWhenFocused(_ text: String, timeout: TimeInterval = 8) {
        let focused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: self)
        _ = XCTWaiter.wait(for: [focused], timeout: timeout)
        let keyboard = XCUIApplication().keyboards.firstMatch
        if keyboard.waitForExistence(timeout: timeout) {
            var previous = CGRect.null
            let deadline = Date().addingTimeInterval(timeout)
            while Date() < deadline {
                let frame = keyboard.frame
                if frame == previous && !frame.isEmpty { break }
                previous = frame
                RunLoop.current.run(until: Date().addingTimeInterval(0.25))
            }
        }
        typeText(text)
    }

    /// Waits until this field reports `expected`, then returns its value for the test's own
    /// assertion. On a slow runner typeText can return before the app has applied every
    /// keystroke: the failure video of run 47761153531 shows "dp700" in the field while the
    /// assertion had read "d".
    func valueAfterTyping(_ expected: String, timeout: TimeInterval = 10) -> String? {
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: self)
        _ = XCTWaiter.wait(for: [settled], timeout: timeout)
        return value as? String
    }
}

extension XCUIApplication {
    /// True when `element` is hittable and lies entirely above the floating dock. The dock's
    /// background is not an accessibility element, so `isHittable` alone can report a row the
    /// dock covers, and a tap there would reach the dock instead.
    func isClearOfDock(_ element: XCUIElement) -> Bool {
        guard element.exists, element.isHittable else { return false }
        guard element.frame.minY >= topEdge else { return false }
        if #available(iOS 26.0, *) {
            let bar = tabBars.firstMatch
            if !bar.exists { return true }
            return element.frame.maxY <= bar.frame.minY
        }
        let dock = buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "vekaid.dock.")).firstMatch
        guard dock.exists else { return true }
        // Dock buttons sit 5 pt inside the dock's rounded panel.
        return element.frame.maxY <= dock.frame.minY - 8
    }

    /// Bottom of the navigation bar: a row scrolled under it is covered as well.
    private var topEdge: CGFloat {
        let bar = navigationBars.firstMatch
        return bar.exists ? bar.frame.maxY : 0
    }

    /// Scrolls with short drags, at most `attempts` times each way, until `element` is clear of
    /// the dock and of the navigation bar. A `swipeUp()` fling can carry a row past the top, under
    /// the navigation bar, where the following tap is lost (run 47754807810, certification lesson).
    func reveal(_ element: XCUIElement, attempts: Int) {
        for index in 0..<(attempts * 2) where !isClearOfDock(element) {
            // A virtualized row may not exist until scrolled into view. Search both directions.
            let above = element.exists
                ? (element.frame.maxY > 0 && element.frame.minY < topEdge)
                : index >= attempts
            let start = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: above ? 0.42 : 0.72))
            let end = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: above ? 0.72 : 0.42))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
    }
}
