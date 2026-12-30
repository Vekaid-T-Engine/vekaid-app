import XCTest
@testable import VEKAIDNative

final class AcademyTicketLabTests: XCTestCase {
    func testOnlyCompleteMinimalRedactionPasses() {
        let fields = TicketLabField.allCases
        let expected: Set<TicketLabField> = [.name, .email, .accessCode]
        for mask in 0..<(1 << fields.count) {
            let removed = Set(fields.indices.filter { (mask & (1 << $0)) != 0 }.map { fields[$0] })
            XCTAssertEqual(TicketLabField.passes(removed), removed == expected)
        }
        XCTAssertEqual(TicketLabField.retained(removing: expected), [.system, .symptom, .reproduction])
    }
}
