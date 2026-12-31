import Foundation

/// Platform-neutral input rules so empty/oversize handling and stale OCR results are testable off-device.
enum NativeAttachmentInputPolicy {
    enum Issue: Error, Equatable { case empty, limit }

    static func issue(byteCount: Int, max: Int) -> Issue? {
        if byteCount == 0 { return .empty }
        return byteCount < 0 || byteCount > max ? .limit : nil
    }
}

/// Tracks which attachment produced the current OCR result. Any file-list change clears the source.
struct NativeAttachmentSelection: Equatable {
    private(set) var epoch = 0
    private(set) var sourceID: UUID?

    mutating func clear() {
        epoch &+= 1
        sourceID = nil
    }

    mutating func start(_ id: UUID) -> Int {
        epoch &+= 1
        sourceID = id
        return epoch
    }

    func accepts(_ ticket: Int, source id: UUID, available: Set<UUID>) -> Bool {
        ticket == epoch && sourceID == id && available.contains(id)
    }
}

#if os(iOS) && canImport(CryptoKit) && canImport(PDFKit) && canImport(Vision)
import CryptoKit
import UniformTypeIdentifiers
import ImageIO
import PDFKit
import Vision
import UIKit

/// Private attachment sidecar: the v1 proof register and older backups are unchanged.
struct NativeEvidenceAttachment: Codable, Equatable, Identifiable, Sendable {
    enum Kind: String, Codable, Sendable {
        case pdf, jpeg, png, heic, heif, txt
        var fileExtension: String { self == .jpeg ? "jpg" : rawValue }
    }
    let id: UUID
    let name: String
    let kind: Kind
    let bytes: Data
    let sha256: String

    static let maxBytes = 5 * 1024 * 1024
    enum Failure: Error, Equatable { case invalid, empty, limit, integrity, conflict, unavailable }

    static func digest(_ bytes: Data) -> String {
        SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
    }

    static func make(bytes: Data, name: String) throws -> Self {
        let kind = try inspect(bytes)
        let label = name.components(separatedBy: .controlCharacters).joined().trimmingCharacters(in: .whitespacesAndNewlines)
        let item = Self(id: UUID(), name: label.isEmpty ? "Document" : String(label.prefix(120)),
                        kind: kind, bytes: bytes, sha256: digest(bytes))
        try item.validate()
        return item
    }

    func validate() throws {
        guard !name.isEmpty, name.count <= 120,
              !name.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) }),
              !bytes.isEmpty, bytes.count <= Self.maxBytes else { throw Failure.invalid }
        guard sha256 == Self.digest(bytes) else { throw Failure.integrity }
        guard try Self.inspect(bytes) == kind else { throw Failure.invalid }
    }

    /// Check actual decoded media rather than trusting file names or content-type hints.
    private static func inspect(_ data: Data) throws -> Kind {
        if let issue = NativeAttachmentInputPolicy.issue(byteCount: data.count, max: maxBytes) {
            throw issue == .empty ? Failure.empty : Failure.limit
        }
        if data.starts(with: Data("%PDF-".utf8)) {
            guard let pdf = PDFDocument(data: data), !pdf.isLocked, (1...40).contains(pdf.pageCount)
            else { throw Failure.invalid }
            return .pdf
        }
        // Plain UTF-8 text is accepted as inert text, never interpreted as markup or commands.
        if data.count <= 256 * 1024, let text = String(data: data, encoding: .utf8),
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !text.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) && ![9, 10, 13].contains(Int($0.value)) }) {
            return .txt
        }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) == 1,
              let raw = CGImageSourceGetType(source), let type = UTType(raw as String),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = (props[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue,
              let h = (props[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue,
              w > 0, h > 0, w <= 16_000, h <= 16_000, w * h <= 40_000_000,
              CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceThumbnailMaxPixelSize: 64
              ] as CFDictionary) != nil
        else { throw Failure.invalid }
        switch type {
        case .jpeg: return .jpeg
        case .png: return .png
        case .heic: return .heic
        case .heif: return .heif
        default: throw Failure.invalid
        }
    }

    /// OCR is local and on demand. PDF text is extracted directly when available;
    /// scans fall back to Vision for at most five pages. Nothing is stored or sent.
    func extractedText() throws -> String {
        try validate()
        var parts: [String] = []
        if kind == .txt {
            guard let text = String(data: bytes, encoding: .utf8) else { throw Failure.invalid }
            return String(text.prefix(12_000))
        }
        if kind == .pdf {
            guard let doc = PDFDocument(data: bytes) else { throw Failure.invalid }
            for index in 0..<min(doc.pageCount, 5) {
                guard let page = doc.page(at: index) else { continue }
                let embedded = page.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if !embedded.isEmpty {
                    parts.append(String(embedded.prefix(12_000)))
                } else if let image = page.thumbnail(of: CGSize(width: 1800, height: 2400), for: .mediaBox).cgImage {
                    parts.append(try Self.recognize(image))
                }
            }
        } else {
            guard let source = CGImageSourceCreateWithData(bytes as CFData, nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 2400
                  ] as CFDictionary) else { throw Failure.invalid }
            parts.append(try Self.recognize(image))
        }
        return String(parts.joined(separator: "\n\n").prefix(12_000))
    }

    private static func recognize(_ image: CGImage) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}

struct NativeEvidenceAttachmentArchive: Codable, Equatable, Sendable {
    let format: String
    let evidenceID: String
    var items: [NativeEvidenceAttachment]
    static let formatName = "vekaid.evidence-attachments.v1"
    static let maxCount = 3
    static let maxArchiveBytes = 22 * 1024 * 1024

    init(evidenceID: String, items: [NativeEvidenceAttachment] = []) {
        self.format = Self.formatName
        self.evidenceID = evidenceID
        self.items = items
    }

    func validate(expectedID: String) throws {
        guard format == Self.formatName, evidenceID == expectedID,
              !evidenceID.isEmpty, evidenceID.utf8.count <= 100,
              items.count <= Self.maxCount,
              Set(items.map(\.id)).count == items.count,
              Set(items.map(\.sha256)).count == items.count
        else { throw NativeEvidenceAttachment.Failure.invalid }
        for item in items { try item.validate() }
    }

    func encoded() throws -> Data {
        try validate(expectedID: evidenceID)
        let raw = try JSONEncoder().encode(self)
        guard raw.count <= Self.maxArchiveBytes else { throw NativeEvidenceAttachment.Failure.limit }
        return raw
    }

    static func decode(_ raw: Data, expectedID: String) throws -> Self {
        guard !raw.isEmpty, raw.count <= maxArchiveBytes else { throw NativeEvidenceAttachment.Failure.limit }
        let archive = try JSONDecoder().decode(Self.self, from: raw)
        try archive.validate(expectedID: expectedID)
        return archive
    }

    mutating func add(_ item: NativeEvidenceAttachment) throws {
        try item.validate()
        if items.contains(where: { $0.sha256 == item.sha256 }) { return }
        guard items.count < Self.maxCount, !items.contains(where: { $0.id == item.id })
        else { throw NativeEvidenceAttachment.Failure.limit }
        items.append(item)
    }

    /// Never replaces existing documents: reject the whole merge if it exceeds the limit.
    func merging(_ incoming: Self) throws -> Self {
        try validate(expectedID: evidenceID)
        try incoming.validate(expectedID: evidenceID)
        var next = self
        for item in incoming.items { try next.add(item) }
        return next
    }
}

struct NativeEvidenceAttachmentStore: Sendable {
    let folder: URL
    let evidenceID: String
    static let maxAccountBytes = 64 * 1024 * 1024

    static func appStore(evidenceID: String) throws -> Self {
        let folder = try NativeAccounts.personalFolder("VEKAID-Local")
            .appendingPathComponent("evidence-attachments-v1", isDirectory: true)
        return Self(folder: folder, evidenceID: evidenceID)
    }

    private var file: URL {
        folder.appendingPathComponent(NativeEvidenceAttachment.digest(Data(evidenceID.utf8)) + ".json")
    }

    /// Bounded streaming read, including a second length check if the provider changes the file.
    static func read(_ url: URL, max: Int) throws -> Data {
        let attr = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attr[.type] as? FileAttributeType == .typeRegular,
              let size = (attr[.size] as? NSNumber)?.intValue else { throw NativeEvidenceAttachment.Failure.limit }
        if let issue = NativeAttachmentInputPolicy.issue(byteCount: size, max: max) {
            throw issue == .empty ? NativeEvidenceAttachment.Failure.empty : NativeEvidenceAttachment.Failure.limit
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var result = Data()
        while result.count <= max {
            guard let piece = try handle.read(upToCount: min(65_536, max + 1 - result.count)),
                  !piece.isEmpty else { break }
            result.append(piece)
        }
        guard !result.isEmpty else { throw NativeEvidenceAttachment.Failure.empty }
        guard result.count <= max else { throw NativeEvidenceAttachment.Failure.limit }
        return result
    }

    func load() throws -> NativeEvidenceAttachmentArchive {
        do {
            return try NativeEvidenceAttachmentArchive.decode(
                Self.read(file, max: NativeEvidenceAttachmentArchive.maxArchiveBytes), expectedID: evidenceID)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return .init(evidenceID: evidenceID)
        }
    }

    func save(_ value: NativeEvidenceAttachmentArchive, replacing baseline: NativeEvidenceAttachmentArchive) throws {
        guard try load() == baseline else { throw NativeEvidenceAttachment.Failure.conflict }
        try value.validate(expectedID: evidenceID)
        let raw = try value.encoded()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // The entire sidecar directory is excluded, even when individual files are atomically replaced.
        var protectedFolder = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try protectedFolder.setResourceValues(values)
        var total = raw.count
        for url in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) where url.standardizedFileURL.path != file.standardizedFileURL.path {
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            guard attrs[.type] as? FileAttributeType == .typeRegular,
                  let size = (attrs[.size] as? NSNumber)?.intValue, size >= 0,
                  size <= Self.maxAccountBytes - total else { throw NativeEvidenceAttachment.Failure.limit }
            total += size
        }
        guard total <= Self.maxAccountBytes else { throw NativeEvidenceAttachment.Failure.limit }
        try raw.write(to: file, options: [.atomic, .completeFileProtection])
    }
}
#endif
