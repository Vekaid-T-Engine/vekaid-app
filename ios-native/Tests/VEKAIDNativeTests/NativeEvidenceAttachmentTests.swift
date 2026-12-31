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

    func testEmptyUnsupportedAndOversizeInputsAreRejectedBeforeReading() throws {
        XCTAssertThrowsError(try NativeEvidenceAttachment.make(bytes: Data(), name: "empty.txt")) {
            XCTAssertEqual($0 as? NativeEvidenceAttachment.Failure, .empty)
        }
        let plain = try NativeEvidenceAttachment.make(bytes: Data("plain text".utf8), name: "notes.txt")
        XCTAssertEqual(plain.kind, .txt)
        XCTAssertThrowsError(try NativeEvidenceAttachment.make(bytes: Data("not an image".utf8), name: "fake.png")) {
            XCTAssertEqual($0 as? NativeEvidenceAttachment.Failure, .invalid)
        }
        let oversized = Data(repeating: 0, count: NativeEvidenceAttachment.maxBytes + 1)
        XCTAssertThrowsError(try NativeEvidenceAttachment.make(bytes: oversized, name: "oversize.png")) {
            XCTAssertEqual($0 as? NativeEvidenceAttachment.Failure, .limit)
        }

        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("vekaid-lot11-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let emptyURL = folder.appendingPathComponent("empty.bin")
        let bigURL = folder.appendingPathComponent("big.bin")
        try Data().write(to: emptyURL)
        try Data(repeating: 1, count: 33).write(to: bigURL)
        XCTAssertThrowsError(try NativeEvidenceAttachmentStore.read(emptyURL, max: 32)) {
            XCTAssertEqual($0 as? NativeEvidenceAttachment.Failure, .empty)
        }
        XCTAssertThrowsError(try NativeEvidenceAttachmentStore.read(bigURL, max: 32)) {
            XCTAssertEqual($0 as? NativeEvidenceAttachment.Failure, .limit)
        }
    }

    func testLocalRemovalOnlyTouchesCurrentAccountArchive() throws {
        let base = FileManager.default.temporaryDirectory.appendingPathComponent("vekaid-lot11-" + UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: base) }
        let accountA = NativeAccounts.Space.account(UUID()).directory(base).appendingPathComponent("evidence-attachments-v1", isDirectory: true)
        let accountB = NativeAccounts.Space.account(UUID()).directory(base).appendingPathComponent("evidence-attachments-v1", isDirectory: true)
        let guest = NativeAccounts.Space.guest.directory(base).appendingPathComponent("evidence-attachments-v1", isDirectory: true)
        XCTAssertNotEqual(accountA, accountB)
        XCTAssertNotEqual(accountA, guest)

        let storeA = NativeEvidenceAttachmentStore(folder: accountA, evidenceID: "proof-1")
        let storeB = NativeEvidenceAttachmentStore(folder: accountB, evidenceID: "proof-1")
        let empty = NativeEvidenceAttachmentArchive(evidenceID: "proof-1")
        let archiveA = try empty.merging(.init(evidenceID: "proof-1", items: [try image()]))
        let archiveB = try empty.merging(.init(evidenceID: "proof-1", items: [try image()]))
        try storeA.save(archiveA, replacing: empty)
        try storeB.save(archiveB, replacing: empty)

        var afterRemoval = archiveA
        afterRemoval.items.removeAll()
        try storeA.save(afterRemoval, replacing: archiveA)

        XCTAssertEqual(try storeA.load(), afterRemoval)
        XCTAssertEqual(try storeB.load(), archiveB)
        XCTAssertNotEqual(try storeB.load(), afterRemoval)
    }
}
#endif
