import XCTest

extension XCUIElement {
    /// The floating VEKAID dock replaced the hidden system tab bar: query its real buttons by label.
    func dockButton(_ title: String) -> XCUIElement {
        buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@", "vekaid.dock.", title)).firstMatch
    }
}

extension XCUIApplication {
    /// True when `element` is hittable and lies entirely above the floating dock. The dock's
    /// background is not an accessibility element, so `isHittable` alone can report a row the
    /// dock covers, and a tap there would reach the dock instead.
    func isClearOfDock(_ element: XCUIElement) -> Bool {
        guard element.exists, element.isHittable else { return false }
        let dock = buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "vekaid.dock.")).firstMatch
        guard dock.exists, dock.isHittable else { return true }
        // Dock buttons sit 5 pt inside the dock's rounded panel.
        return element.frame.maxY <= dock.frame.minY - 8
    }

    /// Swipes up, at most `attempts` times, until `element` is clear of the dock.
    func reveal(_ element: XCUIElement, attempts: Int) {
        for _ in 0..<attempts where !isClearOfDock(element) { swipeUp() }
    }
}
