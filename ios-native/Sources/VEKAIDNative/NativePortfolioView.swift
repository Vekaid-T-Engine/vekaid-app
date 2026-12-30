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
    var linkedOnly = false

    static func linkedTitle(_ language: String) -> String {
        switch language {
        case "fr": return "Preuves du parcours"
        case "de": return "Nachweise im Lernpfad"
        case "es": return "Evidencias del itinerario"
        case "it": return "Prove del percorso"
        case "pt": return "Evidências do percurso"
        case "nl": return "Bewijs uit het leertraject"
        case "ar": return "أدلة مسار التعلم"
        case "ru": return "Подтверждения по учебному маршруту"
        case "hi": return "सीखने के मार्ग से जुड़े प्रमाण"
        case "tr": return "Öğrenme yolunun kanıtları"
        case "id": return "Bukti jalur belajar"
        case "vi": return "Minh chứng của lộ trình"
        case "ja": return "学習コースの成果"
        case "ko": return "학습 경로의 증빙 자료"
        case "zh-Hans": return "学习路径成果"
        default: return "Learning path evidence"
        }
    }
    @State private var selected = Set<String>()
    @State private var draftNotice: String?
    @State private var application: ApplicationDraft?
    @State private var deletingApplication = false
    @State private var hasDraft = false

    private func t(_ key: NativeExpansionCopy.Key) -> String { NativeExpansionCopy.text(key, language.identifier) }
    private var chosen: [NativeSkillEvidence] { records.filter { selected.contains($0.id) } }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                NavigationLink {
                    NativePortfolioPreview(language: language, entries: chosen, startInCV: true)
                } label: { Label(NativeCVCopy.text(.cv, language.identifier), systemImage: "doc.text") }
                Text(t(.privateWarning)).font(.footnote).foregroundStyle(.secondary)
                if !linkedOnly {
                    if let application {
                        let linked = records.filter { application.arguments[$0.id] != nil }
                        NavigationLink {
                            NativeApplicationPrep(language: language, entries: linked, draft: application)
                        } label: {
                            Label(language.identifier == "fr" ? "Reprendre ma candidature" : "Resume application", systemImage: "doc.text")
                        }
                        if linked.count != application.arguments.count {
                            Text(language.identifier == "fr"
                                 ? "Une preuve est indisponible : son texte reste récupérable dans le brouillon, sans être partagé."
                                 : "A proof is unavailable: its text can still be recovered from the draft and is never shared.")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Button(language.identifier == "fr" ? "Supprimer la candidature enregistrée" : "Delete saved application", role: .destructive) {
                            deletingApplication = true
                        }
                    }
                    if hasDraft {
                        Button(t(.resumeDraft)) { restoreDraft() }
                        Button(t(.clearDraft), role: .destructive) { clearDraft() }
                    }
                    Button(t(.saveDraft)) { saveDraft() }.disabled(chosen.isEmpty)
                }
                if let draftNotice { Text(draftNotice).font(.footnote).foregroundStyle(.secondary) }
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
                    NativeApplicationPrep(language: language, entries: chosen, allowSave: !linkedOnly)
                } label: {
                    Label(language.identifier == "fr" ? "Préparer une candidature" : "Prepare an application",
                          systemImage: "briefcase")
                }
                .disabled(chosen.isEmpty)
                .accessibilityIdentifier("native-portfolio-application")
                NavigationLink {
                    NativePortfolioPreview(language: language, entries: chosen)
                } label: { Label(NativeCVCopy.text(.open, language.identifier), systemImage: "doc.text.magnifyingglass") }
                .accessibilityIdentifier("native-portfolio-preview")
            }
        }
        .navigationTitle(linkedOnly ? Self.linkedTitle(language.identifier) : t(.portfolio))
        .onAppear {
            guard !linkedOnly else { return }
            checkDraft()
            do { application = try ApplicationDraft.load() }
            catch { application = nil; draftNotice = language.identifier == "fr" ? "Lecture de la candidature impossible." : "Cannot read application draft." }
        }
        .confirmationDialog(language.identifier == "fr" ? "Supprimer ce brouillon ?" : "Delete this draft?", isPresented: $deletingApplication, titleVisibility: .visible) {
            Button(language.identifier == "fr" ? "Supprimer" : "Delete", role: .destructive) {
                do {
                    try FileManager.default.removeItem(at: ApplicationDraft.location())
                    application = nil
                } catch { draftNotice = language.identifier == "fr" ? "Suppression impossible." : "Could not delete draft." }
            }
        }
    }

    private func checkDraft() {
        do { hasDraft = !(try NativePortfolioDraft.read()).isEmpty }
        catch { draftNotice = t(.saveError) }
    }
    private func saveDraft() {
        do {
            try NativePortfolioDraft.write(Set(chosen.map(\.id)))
            hasDraft = true
            draftNotice = t(.draftSaved)
        } catch { draftNotice = t(.saveError) }
    }
    private func restoreDraft() {
        do {
            let draft = try NativePortfolioDraft.read()
            selected = draft.intersection(Set(records.map(\.id)))
            draftNotice = nil
        } catch { draftNotice = t(.saveError) }
    }
    private func clearDraft() {
        do {
            try NativePortfolioDraft.clear()
            hasDraft = false
            draftNotice = nil
        } catch { draftNotice = t(.saveError) }
    }
}

struct NativePortfolioPreview: View {
    let language: NativeShellLocale
    let entries: [NativeSkillEvidence]
    @State private var document: NativePortfolioDocument?
    @State private var exporting = false
    @State private var type: UTType = .html
    @State private var failure = false
    @State private var confirmed = false
    @State private var cvMode = false
    @State private var cv = NativeCVProfile()
    @State private var cvNotice: String?

    init(language: NativeShellLocale, entries: [NativeSkillEvidence], startInCV: Bool = false) {
        self.language = language
        self.entries = entries
        _cvMode = State(initialValue: startInCV)
    }

    private var ready: Bool { confirmed && (cvMode ? cv.valid : !entries.isEmpty) }
    private func c(_ key: NativeCVCopy.Key) -> String { NativeCVCopy.text(key, language.identifier) }

    private func t(_ key: NativeExpansionCopy.Key) -> String { NativeExpansionCopy.text(key, language.identifier) }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Toggle(c(.cv), isOn: $cvMode)
                if cvMode {
                    Text(c(.guidance)).font(.footnote).foregroundStyle(.secondary)
                    TextField(c(.name), text: $cv.name)
                    TextField(c(.role), text: $cv.role)
                    TextField(c(.contact), text: $cv.contact, axis: .vertical)
                    TextField(c(.summary), text: $cv.summary, axis: .vertical).lineLimit(3...6)
                    TextField(c(.experience), text: $cv.experience, axis: .vertical).lineLimit(3...8)
                    TextField(c(.education), text: $cv.education, axis: .vertical).lineLimit(2...6)
                    TextField(c(.skills), text: $cv.skills, axis: .vertical).lineLimit(2...6)
                    TextField(c(.languages), text: $cv.languages, axis: .vertical)
                    Button(t(.saveDraft)) {
                        do { try NativeCVDraft.write(cv); cvNotice = t(.draftSaved) }
                        catch { cvNotice = t(.saveError) }
                    }.disabled(!cv.valid)
                    Button(t(.resumeDraft)) {
                        do { cv = try NativeCVDraft.read(); cvNotice = nil }
                        catch { cvNotice = t(.saveError) }
                        confirmed = false
                    }
                    Button(t(.clearDraft), role: .destructive) {
                        do { try NativeCVDraft.clear(); cv = NativeCVProfile(); cvNotice = nil }
                        catch { cvNotice = t(.saveError) }
                        confirmed = false
                    }
                    if let cvNotice { Text(cvNotice).font(.footnote).foregroundStyle(.secondary) }
                }
            }
            Section {
                Text(t(.privateWarning)).font(.footnote).foregroundStyle(.secondary)
                ForEach(entries) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(NativeSkillEvidenceCopy.skillTitle(item.skill, language)).font(.headline)
                        Text(NativeSkillEvidenceCopy.kindTitle(item.source, language)).font(.subheadline)
                        Text(verbatim: item.proof).textSelection(.enabled)
                        if !NativePortfolioExport.shareReference(item).isEmpty { Text(verbatim: NativePortfolioExport.shareReference(item)).font(.footnote).textSelection(.enabled) }
                        Text(verbatim: String(item.createdAt.prefix(10))).font(.caption)
                    }
                }
            }
            Section {
                Toggle(t(.confirmExport), isOn: $confirmed)
                Button(t(.exportHTML)) { prepare(.html) }
                    .accessibilityIdentifier("native-portfolio-export-html")
                    .disabled(!ready)
                #if os(iOS) && canImport(UIKit)
                Button(t(.exportPDF)) { prepare(.pdf) }
                    .accessibilityIdentifier("native-portfolio-export-pdf")
                    .disabled(!ready)
                #endif
                if failure { Text(t(.saveError)).foregroundStyle(.secondary) }
            }
        }
        .navigationTitle(cvMode ? c(.cv) : t(.preview))
        .onChange(of: entries) { _ in confirmed = false }
        .onChange(of: cvMode) { _ in confirmed = false }
        .onChange(of: cv) { _ in confirmed = false }
        .fileExporter(isPresented: $exporting, document: document, contentType: type,
                      defaultFilename: cvMode ? "VEKAID-CV" : "VEKAID-Portfolio") { result in
            defer { document = nil }
            if case .failure(let error) = result, (error as? CocoaError)?.code != .userCancelled { failure = true }
        }
    }

    private func prepare(_ format: UTType) {
        do {
            guard ready else { return }
            try NativeEvidenceRegister.validate(entries)
            let bytes: Data
            if format == .html { bytes = NativePortfolioExport.html(entries, language: language, cv: cvMode ? cv : nil) }
            else {
                #if os(iOS) && canImport(UIKit)
                bytes = try NativePortfolioExport.pdf(entries, language: language, cv: cvMode ? cv : nil)
                #else
                throw NativeEvidenceRegister.Failure.incompatible
                #endif
            }
            guard !bytes.isEmpty, bytes.count <= 20_000_000 else { throw NativeEvidenceRegister.Failure.limit }
            type = format
            document = NativePortfolioDocument(bytes: bytes)
            confirmed = false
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
    static func shareReference(_ item: NativeSkillEvidence) -> String {
        let value = item.ref.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.hasPrefix("vekaid-"),
              let url = URL(string: value),
              let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
              let host = url.host?.lowercased(), !host.isEmpty,
              url.user == nil, url.password == nil,
              !isPrivateHost(host) else { return "" }
        return value
    }

    private static func isPrivateHost(_ host: String) -> Bool {
        // A syntactic filter, not a DNS/public-reachability assertion. Exclude all literal
        // addresses and local/private naming conventions rather than risk exporting them.
        let name = host.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        if !name.contains(".") || name.contains(":") || name.contains("[") { return true }
        if name.split(separator: ".").allSatisfy({ $0.allSatisfy(\.isNumber) }) { return true }
        return [".local", ".localhost", ".localdomain", ".internal", ".lan", ".home", ".home.arpa", ".ts.net"]
            .contains { name.hasSuffix($0) }
    }

    private static func escaped(_ value: String) -> String {
        value.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }

    static func html(_ entries: [NativeSkillEvidence], language: NativeShellLocale, cv: NativeCVProfile? = nil) -> Data {
        guard cv?.valid != false else { return Data() }
        let lang = escaped(language.identifier)
        let dir = language.identifier == "ar" ? "rtl" : "ltr"
        let disclaimer = entries.isEmpty && cv != nil ? "" : escaped(NativeExpansionCopy.text(.privateWarning, language.identifier))
        let rows = entries.map { item in
            "<article><h2>" + escaped(NativeSkillEvidenceCopy.skillTitle(item.skill, language))
              + "</h2><p>" + escaped(NativeSkillEvidenceCopy.kindTitle(item.source, language)) + " · "
              + escaped(String(item.createdAt.prefix(10))) + "</p><p>" + escaped(item.proof)
              + "</p><p>" + escaped(shareReference(item)) + "</p></article>"
        }.joined()
        let title = escaped(cv == nil ? NativeExpansionCopy.text(.portfolio, language.identifier) : NativeCVCopy.text(.cv, language.identifier))
        let header: String
        if let cv {
            header = "<h1>" + escaped(cv.name) + "</h1><p>" + escaped(cv.role) + "</p>" + cv.sections(language.identifier).map { label, value in
                "<article><h2>" + escaped(label) + "</h2><p>" + escaped(value) + "</p></article>"
            }.joined()
        } else { header = "<h1>VEKAID " + title + "</h1>" }
        return Data(("<!doctype html><html lang=\"" + lang + "\" dir=\"" + dir
            + "\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
            + "<title>VEKAID " + title + "</title><style>body{font-family:system-ui;max-width:760px;margin:2rem auto;padding:0 1rem;color:#222}article{border-top:1px solid #bbb;padding:1rem 0}p{white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.55}</style>"
            + "</head><body>" + header + "<p>" + disclaimer + "</p>" + rows + "</body></html>").utf8)
    }

    #if os(iOS) && canImport(UIKit)
    @MainActor static func pdf(_ entries: [NativeSkillEvidence], language: NativeShellLocale, cv: NativeCVProfile? = nil) throws -> Data {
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
        if let cv {
            guard cv.valid else { throw NativeEvidenceRegister.Failure.invalid }
            append(cv.name, font: .boldSystemFont(ofSize: 26))
            append(cv.role, font: .systemFont(ofSize: 16))
            for (label, value) in cv.sections(language.identifier) {
                append(label, font: .boldSystemFont(ofSize: 16))
                append(value, font: .systemFont(ofSize: 12))
            }
        } else {
            append("VEKAID · " + NativeExpansionCopy.text(.portfolio, language.identifier), font: .boldSystemFont(ofSize: 24))
        }
        if cv == nil || !entries.isEmpty { append(NativeExpansionCopy.text(.privateWarning, language.identifier), font: .systemFont(ofSize: 10)) }
        for item in entries {
            append(NativeSkillEvidenceCopy.skillTitle(item.skill, language), font: .boldSystemFont(ofSize: 17))
            append(NativeSkillEvidenceCopy.kindTitle(item.source, language) + " · " + String(item.createdAt.prefix(10)), font: .systemFont(ofSize: 11))
            append(item.proof, font: .systemFont(ofSize: 12))
            if !shareReference(item).isEmpty { append(shareReference(item), font: .systemFont(ofSize: 10)) }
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


/// A private draft stores selection IDs only. Resuming never exports or confirms a share.
enum NativePortfolioDraft {
    static func url() throws -> URL {
        try NativeAccounts.personalFolder("VEKAID-Local").appendingPathComponent("portfolio-selection-v1.json")
    }

    static func read() throws -> Set<String> {
        do {
            let bytes = try NativeWorkspace.boundedRead(url())
            guard bytes.count <= 128_000 else { throw NativeEvidenceRegister.Failure.limit }
            let values = try JSONDecoder().decode([String].self, from: bytes)
            guard Set(values).count == values.count else { throw NativeEvidenceRegister.Failure.duplicate }
            let ids = Set(values)
            try validate(ids)
            return ids
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile { return [] }
    }

    private static func validate(_ ids: Set<String>) throws {
        guard ids.count <= NativeEvidenceRegister.maxEntries, ids.allSatisfy({
            !$0.isEmpty && $0.utf8.count <= 100 && $0.range(of: #"^[A-Za-z0-9][A-Za-z0-9.\-]*\z"#, options: .regularExpression) != nil
        }) else { throw NativeEvidenceRegister.Failure.invalid }
    }
    static func write(_ ids: Set<String>) throws {
        try validate(ids)
        let path = try url()
        let bytes = try JSONEncoder().encode(ids.sorted())
        guard bytes.count <= 128_000 else { throw NativeEvidenceRegister.Failure.limit }
        try FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try bytes.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try bytes.write(to: path, options: [.atomic])
        #endif
    }
    static func clear() throws {
        let path = try url()
        do { try FileManager.default.removeItem(at: path) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {}
    }
}


/// User-authored CV details. Nothing is inferred from quiz scores or fabricated.
struct NativeCVProfile: Codable, Equatable {
    var name = ""
    var role = ""
    var contact = ""
    var summary = ""
    var experience = ""
    var education = ""
    var skills = ""
    var languages = ""

    var valid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !role.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        [name, role, contact, summary, experience, education, skills, languages].allSatisfy { $0.utf8.count <= 4_000 }
    }

    func sections(_ language: String) -> [(String, String)] {
        let values: [(NativeCVCopy.Key, String)] = [(.contact, contact), (.summary, summary), (.experience, experience), (.education, education), (.skills, skills), (.languages, languages)]
        return values.compactMap { key, value in
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : (NativeCVCopy.text(key, language), trimmed)
        }
    }
}

enum NativeCVDraft {
    private static func url() throws -> URL {
        try NativeAccounts.personalFolder("VEKAID-Local").appendingPathComponent("cv-draft-v1.json")
    }
    static func read() throws -> NativeCVProfile {
        let data = try NativeWorkspace.boundedRead(url())
        guard data.count <= 128_000 else { throw NativeEvidenceRegister.Failure.limit }
        let profile = try JSONDecoder().decode(NativeCVProfile.self, from: data)
        guard profile.valid else { throw NativeEvidenceRegister.Failure.invalid }
        return profile
    }
    static func write(_ value: NativeCVProfile) throws {
        guard value.valid else { throw NativeEvidenceRegister.Failure.invalid }
        let data = try JSONEncoder().encode(value)
        guard data.count <= 128_000 else { throw NativeEvidenceRegister.Failure.limit }
        let path = try url()
        try FileManager.default.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try data.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: path, options: [.atomic])
        #endif
    }
    static func clear() throws {
        do { try FileManager.default.removeItem(at: url()) }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {}
    }
}

enum NativeCVCopy {
    enum Key: Int, CaseIterable { case open, cv, name, role, contact, summary, experience, education, skills, languages, guidance }
    static func text(_ key: Key, _ language: String) -> String {
        let rows: [String: [String]] = [
            "fr": ["Portfolio et CV","Créer un CV","Prénom et nom","Poste recherché","Coordonnées (facultatif)","Présentation","Expériences professionnelles","Formations","Compétences déclarées","Langues","Indique ton vrai nom et le poste visé. Les autres champs sont facultatifs. Ne partage aucune donnée confidentielle."],
            "en": ["Portfolio and résumé","Create a résumé","Full name","Target role","Contact details (optional)","Profile","Work experience","Education","Self-reported skills","Languages","Enter your real name and target role. Other fields are optional. Do not share confidential information."],
            "de": ["Portfolio und Lebenslauf","Lebenslauf erstellen","Vor- und Nachname","Zielposition","Kontaktdaten (optional)","Profil","Berufserfahrung","Ausbildung","Selbst angegebene Fähigkeiten","Sprachen","Gib deinen echten Namen und die Zielposition an. Andere Felder sind optional. Teile keine vertraulichen Daten."],
            "es": ["Portafolio y CV","Crear un CV","Nombre completo","Puesto deseado","Contacto (opcional)","Perfil","Experiencia profesional","Formación","Competencias declaradas","Idiomas","Indica tu nombre real y el puesto deseado. Los demás campos son opcionales. No compartas información confidencial."],
            "it": ["Portfolio e CV","Crea un CV","Nome e cognome","Ruolo desiderato","Contatti (facoltativo)","Profilo","Esperienza professionale","Formazione","Competenze dichiarate","Lingue","Inserisci il tuo vero nome e il ruolo desiderato. Gli altri campi sono facoltativi. Non condividere dati riservati."],
            "pt": ["Portfólio e currículo","Criar currículo","Nome completo","Cargo pretendido","Contato (opcional)","Perfil","Experiência profissional","Formação","Competências declaradas","Idiomas","Informe seu nome real e o cargo pretendido. Os demais campos são opcionais. Não compartilhe dados confidenciais."],
            "nl": ["Portfolio en cv","Cv maken","Volledige naam","Gewenste functie","Contactgegevens (optioneel)","Profiel","Werkervaring","Opleiding","Zelf opgegeven vaardigheden","Talen","Vul je echte naam en gewenste functie in. De overige velden zijn optioneel. Deel geen vertrouwelijke gegevens."],
            "ru": ["Портфолио и резюме","Создать резюме","Полное имя","Желаемая должность","Контакты (необязательно)","О себе","Опыт работы","Образование","Заявленные навыки","Языки","Укажите настоящее имя и желаемую должность. Остальные поля необязательны. Не раскрывайте конфиденциальные данные."],
            "tr": ["Portföy ve özgeçmiş","Özgeçmiş oluştur","Ad ve soyad","Hedef pozisyon","İletişim (isteğe bağlı)","Profil","İş deneyimi","Eğitim","Beyan edilen beceriler","Diller","Gerçek adını ve hedef pozisyonu gir. Diğer alanlar isteğe bağlıdır. Gizli bilgi paylaşma."],
            "ar": ["ملف الأعمال والسيرة الذاتية","إنشاء سيرة ذاتية","الاسم الكامل","الوظيفة المستهدفة","بيانات الاتصال (اختياري)","نبذة شخصية","الخبرة المهنية","التعليم","المهارات المصرح بها","اللغات","أدخل اسمك الحقيقي والوظيفة المستهدفة. الحقول الأخرى اختيارية. لا تشارك معلومات سرية."],
            "hi": ["पोर्टफोलियो और रिज़्यूमे","रिज़्यूमे बनाएँ","पूरा नाम","लक्षित पद","संपर्क (वैकल्पिक)","परिचय","कार्य अनुभव","शिक्षा","स्वयं बताए कौशल","भाषाएँ","अपना वास्तविक नाम और लक्षित पद दर्ज करें। अन्य फ़ील्ड वैकल्पिक हैं। गोपनीय जानकारी साझा न करें।"],
            "ja": ["ポートフォリオと履歴書","履歴書を作成","氏名","希望職種","連絡先（任意）","自己紹介","職務経験","学歴・研修","自己申告スキル","言語","本名と希望職種を入力してください。他の項目は任意です。機密情報は共有しないでください。"],
            "ko": ["포트폴리오 및 이력서","이력서 만들기","이름","희망 직무","연락처 (선택)","소개","경력","학력 및 교육","자기 신고 기술","언어","실명과 희망 직무를 입력하세요. 나머지 항목은 선택 사항입니다. 기밀 정보는 공유하지 마세요."],
            "zh-Hans": ["作品集与简历","创建简历","姓名","目标职位","联系方式（可选）","个人简介","工作经历","教育与培训","自述技能","语言","请输入真实姓名和目标职位。其他字段为可选项。请勿分享机密信息。"],
            "vi": ["Hồ sơ năng lực và CV","Tạo CV","Họ và tên","Vị trí mong muốn","Liên hệ (không bắt buộc)","Giới thiệu","Kinh nghiệm làm việc","Học vấn","Kỹ năng tự khai","Ngôn ngữ","Nhập tên thật và vị trí mong muốn. Các mục khác không bắt buộc. Không chia sẻ thông tin mật."],
            "id": ["Portofolio dan CV","Buat CV","Nama lengkap","Posisi yang dituju","Kontak (opsional)","Profil","Pengalaman kerja","Pendidikan","Keahlian yang dilaporkan sendiri","Bahasa","Isi nama asli dan posisi yang dituju. Kolom lain opsional. Jangan bagikan informasi rahasia."]
        ]
        return (rows[language] ?? rows["en"]!)[key.rawValue]
    }
}
