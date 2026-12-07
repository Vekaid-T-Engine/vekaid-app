import XCTest

extension XCUIElement {
    /// The floating VEKAID dock replaced the hidden system tab bar: query its real buttons by label.
    func dockButton(_ title: String) -> XCUIElement {
        buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@", "vekaid.dock.", title)).firstMatch
    }
}
