import SwiftUI
import UniformTypeIdentifiers
#if os(iOS) && canImport(UIKit)
import UIKit
import CoreText
#endif

/// Public exports require a new, explicit selection and a preview. The private register stays unchanged.
struct NativePortfolioView: View {
    let language: NativeShellLocale
    let records: [NativeSkillEvidence]
    @State private var selected = Set<String>()

    private func t(_ key: NativeExpansionCopy.Key) -> String { NativeExpansionCopy.text(key, language.identifier) }
    private var chosen: [NativeSkillEvidence] { records.filter { selected.contains($0.id) } }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(t(.privateWarning)).font(.footnote).foregroundStyle(.secondary)
                if records.isEmpty { Text(t(.emptySelection)).foregroundStyle(.secondary) }
                ForEach(records.sorted { $0.createdAt > $1.createdAt }) { item in
                    Button {
                        if selected.contains(item.id) { selected.remove(item.id) } else { selected.insert(item.id) }
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: selected.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(NativeSkillEvidenceCopy.skillTitle(item.skill, language)).font(.headline)
                                Text(verbatim: item.proof).lineLimit(4)
                                Text(verbatim: String(item.createdAt.prefix(10))).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected.contains(item.id) ? [.isSelected] : [])
                }
                NavigationLink {
                    NativePortfolioPreview(language: language, entries: chosen)
                } label: { Label(t(.preview), systemImage: "doc.text.magnifyingglass") }
                .disabled(chosen.isEmpty)
                .accessibilityIdentifier("native-portfolio-preview")
            }
        }
        .navigationTitle(t(.portfolio))
    }
}

private struct NativePortfolioPreview: View {
    let language: NativeShellLocale
    let entries: [NativeSkillEvidence]
    @State private var document: NativePortfolioDocument?
    @State private var exporting = false
    @State private var type: UTType = .html
    @State private var failure = false

    private func t(_ key: NativeExpansionCopy.Key) -> String { NativeExpansionCopy.text(key, language.identifier) }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(t(.privateWarning)).font(.footnote).foregroundStyle(.secondary)
                ForEach(entries) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(NativeSkillEvidenceCopy.skillTitle(item.skill, language)).font(.headline)
                        Text(NativeSkillEvidenceCopy.kindTitle(item.source, language)).font(.subheadline)
                        Text(verbatim: item.proof).textSelection(.enabled)
                        if !item.ref.isEmpty { Text(verbatim: item.ref).font(.footnote).textSelection(.enabled) }
                        Text(verbatim: String(item.createdAt.prefix(10))).font(.caption)
                    }
                }
            }
            Section {
                Button(t(.exportHTML)) { prepare(.html) }
                    .accessibilityIdentifier("native-portfolio-export-html")
                #if os(iOS) && canImport(UIKit)
                Button(t(.exportPDF)) { prepare(.pdf) }
                    .accessibilityIdentifier("native-portfolio-export-pdf")
                #endif
                if failure { Text(t(.saveError)).foregroundStyle(.secondary) }
            }
        }
        .navigationTitle(t(.preview))
        .fileExporter(isPresented: $exporting, document: document, contentType: type,
                      defaultFilename: "VEKAID-Portfolio") { result in
            defer { document = nil }
            if case .failure(let error) = result, (error as? CocoaError)?.code != .userCancelled { failure = true }
        }
    }

    private func prepare(_ format: UTType) {
        do {
            try NativeEvidenceRegister.validate(entries)
            guard !entries.isEmpty else { throw NativeEvidenceRegister.Failure.invalid }
            let bytes: Data
            if format == .html { bytes = NativePortfolioExport.html(entries, language: language) }
            else {
                #if os(iOS) && canImport(UIKit)
                bytes = try NativePortfolioExport.pdf(entries, language: language)
                #else
                throw NativeEvidenceRegister.Failure.incompatible
                #endif
            }
            guard bytes.count <= 20_000_000 else { throw NativeEvidenceRegister.Failure.limit }
            type = format
            document = NativePortfolioDocument(bytes: bytes)
            failure = false
            exporting = true
        } catch { failure = true }
    }
}

private struct NativePortfolioDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.html, .pdf]
    let bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let value = configuration.file.regularFileContents, value.count <= 20_000_000
        else { throw NativeEvidenceRegister.Failure.limit }
        bytes = value
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: bytes) }
}

enum NativePortfolioExport {
    private static func escaped(_ value: String) -> String {
        value.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }

    static func html(_ entries: [NativeSkillEvidence], language: NativeShellLocale) -> Data {
        let lang = escaped(language.identifier)
        let dir = language.identifier == "ar" ? "rtl" : "ltr"
        let disclaimer = escaped(NativeExpansionCopy.text(.privateWarning, language.identifier))
        let rows = entries.map { item in
            "<article><h2>" + escaped(NativeSkillEvidenceCopy.skillTitle(item.skill, language))
              + "</h2><p>" + escaped(NativeSkillEvidenceCopy.kindTitle(item.source, language)) + " · "
              + escaped(String(item.createdAt.prefix(10))) + "</p><p>" + escaped(item.proof)
              + "</p><p>" + escaped(item.ref) + "</p></article>"
        }.joined()
        let title = escaped(NativeExpansionCopy.text(.portfolio, language.identifier))
        return Data(("<!doctype html><html lang=\"" + lang + "\" dir=\"" + dir
            + "\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
            + "<title>VEKAID " + title + "</title><style>body{font-family:system-ui;max-width:760px;margin:2rem auto;padding:0 1rem;color:#222}article{border-top:1px solid #bbb;padding:1rem 0}p{white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.55}</style>"
            + "</head><body><h1>VEKAID " + title + "</h1><p>" + disclaimer + "</p>" + rows + "</body></html>").utf8)
    }

    #if os(iOS) && canImport(UIKit)
    @MainActor static func pdf(_ entries: [NativeSkillEvidence], language: NativeShellLocale) throws -> Data {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 4
        paragraph.paragraphSpacing = 9
        paragraph.baseWritingDirection = language.identifier == "ar" ? .rightToLeft : .leftToRight
        let result = NSMutableAttributedString(string: "")
        func append(_ value: String, font: UIFont) {
            result.append(NSAttributedString(string: value + "\n", attributes: [
                .font: font, .foregroundColor: UIColor.black, .paragraphStyle: paragraph
            ]))
        }
        append("VEKAID · " + NativeExpansionCopy.text(.portfolio, language.identifier), font: .boldSystemFont(ofSize: 24))
        append(NativeExpansionCopy.text(.privateWarning, language.identifier), font: .systemFont(ofSize: 10))
        for item in entries {
            append(NativeSkillEvidenceCopy.skillTitle(item.skill, language), font: .boldSystemFont(ofSize: 17))
            append(NativeSkillEvidenceCopy.kindTitle(item.source, language) + " · " + String(item.createdAt.prefix(10)), font: .systemFont(ofSize: 11))
            append(item.proof, font: .systemFont(ofSize: 12))
            if !item.ref.isEmpty { append(item.ref, font: .systemFont(ofSize: 10)) }
        }
        let framesetter = CTFramesetterCreateWithAttributedString(result as CFAttributedString)
        let bounds = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
        let path = CGPath(rect: bounds.insetBy(dx: 42, dy: 42), transform: nil)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        var offset = 0
        var pages = 0
        let bytes = renderer.pdfData { context in
            while offset < result.length && pages < 250 {
                context.beginPage()
                let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: offset, length: 0), path, nil)
                let length = CTFrameGetVisibleStringRange(frame).length
                guard length > 0 else { break }
                let cg = context.cgContext
                cg.saveGState()
                cg.textMatrix = .identity
                cg.translateBy(x: 0, y: bounds.height)
                cg.scaleBy(x: 1, y: -1)
                CTFrameDraw(frame, cg)
                cg.restoreGState()
                offset += length
                pages += 1
            }
        }
        guard offset == result.length, pages > 0 else { throw NativeEvidenceRegister.Failure.limit }
        return bytes
    }
    #endif
}
