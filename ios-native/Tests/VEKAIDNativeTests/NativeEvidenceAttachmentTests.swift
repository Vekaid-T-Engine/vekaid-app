#if os(iOS) && canImport(CryptoKit) && canImport(PDFKit) && canImport(Vision)
import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeEvidenceAttachmentTests: XCTestCase {
    private func image() throws -> NativeEvidenceAttachment {
        let bytes = try XCTUnwrap(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jNukAAAAASUVORK5CYII="))
        return try NativeEvidenceAttachment.make(bytes: bytes, name: "sample.png")
    }

    func testArchiveRejectsCrossEvidenceAndTamperedHash() throws {
        let file = try image()
        let archive = NativeEvidenceAttachmentArchive(evidenceID: "proof-1", items: [file])
        let data = try archive.encoded()
        XCTAssertEqual(try NativeEvidenceAttachmentArchive.decode(data, expectedID: "proof-1"), archive)
        XCTAssertThrowsError(try NativeEvidenceAttachmentArchive.decode(data, expectedID: "proof-2"))
        let damaged = NativeEvidenceAttachment(id: file.id, name: file.name, kind: file.kind,
                                               bytes: file.bytes, sha256: String(repeating: "0", count: 64))
        XCTAssertThrowsError(try damaged.validate()) {
            XCTAssertEqual($0 as? NativeEvidenceAttachment.Failure, .integrity)
        }
    }

    func testIdempotentMergeAndRejectInvalidInput() throws {
        let item = try image()
        let original = NativeEvidenceAttachmentArchive(evidenceID: "proof-1", items: [item])
        XCTAssertEqual(try original.merging(original), original)
        XCTAssertThrowsError(try NativeEvidenceAttachment.make(bytes: Data("not an image".utf8), name: "fake.png"))
        XCTAssertThrowsError(try NativeEvidenceAttachment.make(bytes: Data(repeating: 0, count: NativeEvidenceAttachment.maxBytes + 1), name: "oversize.png"))
    }

    func testCopyHasSixteenCompleteRows() {
        for locale in ["fr", "en", "de", "es", "it", "pt", "nl", "ru", "tr", "ar", "hi", "ja", "ko", "zh-Hans", "vi", "id"] {
            XCTAssertTrue(NativeAttachmentCopy.complete(locale), locale)
        }
    }
}
#endif
