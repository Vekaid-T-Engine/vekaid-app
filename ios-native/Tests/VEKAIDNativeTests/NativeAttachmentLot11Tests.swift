import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeAttachmentLot11Tests: XCTestCase {
    func testInputPolicyDistinguishesEmptyFromLimit() {
        XCTAssertNil(NativeAttachmentInputPolicy.issue(byteCount: 1, max: 8))
        XCTAssertNil(NativeAttachmentInputPolicy.issue(byteCount: 8, max: 8))
        XCTAssertEqual(NativeAttachmentInputPolicy.issue(byteCount: 0, max: 8), .empty)
        XCTAssertEqual(NativeAttachmentInputPolicy.issue(byteCount: 9, max: 8), .limit)
        XCTAssertEqual(NativeAttachmentInputPolicy.issue(byteCount: -1, max: 8), .limit)
    }

    func testRecognitionTicketIsRejectedAfterFileChangeOrRemoval() {
        let first = UUID()
        let second = UUID()
        var selection = NativeAttachmentSelection()

        let firstTicket = selection.start(first)
        XCTAssertTrue(selection.accepts(firstTicket, source: first, available: [first]))
        XCTAssertFalse(selection.accepts(firstTicket, source: second, available: [first, second]))

        let secondTicket = selection.start(second)
        XCTAssertFalse(selection.accepts(firstTicket, source: first, available: [first, second]))
        XCTAssertTrue(selection.accepts(secondTicket, source: second, available: [first, second]))
        XCTAssertFalse(selection.accepts(secondTicket, source: second, available: [first]))

        selection.clear()
        XCTAssertNil(selection.sourceID)
        XCTAssertFalse(selection.accepts(secondTicket, source: second, available: [first, second]))

        let afterRemoval = selection.start(first)
        XCTAssertFalse(selection.accepts(afterRemoval, source: first, available: []))
    }

    func testEmptyAndUnsupportedCopyIsCompleteInSixteenLocales() {
        let locales = ["fr", "en", "de", "es", "it", "pt", "nl", "ru", "tr", "ar", "hi", "ja", "ko", "zh-Hans", "vi", "id"]
        for locale in locales {
            XCTAssertTrue(NativeAttachmentCopy.complete(locale), locale)
            let empty = NativeAttachmentCopy.text(.empty, locale)
            let unsupported = NativeAttachmentCopy.text(.unsupported, locale)
            XCTAssertFalse(empty.isEmpty, locale)
            XCTAssertFalse(unsupported.isEmpty, locale)
            XCTAssertNotEqual(empty, unsupported, locale)
            XCTAssertNotEqual(empty, NativeAttachmentCopy.text(.failed, locale), locale)
            XCTAssertNotEqual(unsupported, NativeAttachmentCopy.text(.failed, locale), locale)
        }
        XCTAssertEqual(NativeAttachmentCopy.text(.empty, "fr"), "Fichier vide : choisis un document non vide.")
        XCTAssertEqual(NativeAttachmentCopy.text(.unsupported, "en"),
                       "Unsupported format or unreadable document. Use PDF, JPEG, PNG, HEIC/HEIF image or UTF-8 text.")
    }
}
