import SwiftUI
import Foundation
import UniformTypeIdentifiers

enum AcademyRoute: Hashable { case certifications }

struct AcademyView: View {
    @Environment(\.locale) private var systemLocale
    @Namespace private var academyMotion
    @State private var catalogue: AcademyIndex?
    @State private var language: AcademyLanguage?
    @AppStorage(NativeShellLocale.preferenceKey) private var chosenLocale = ""
    @State private var query = ""
    @State private var progress = AcademyProgress()
    @State private var dataFailed = false
    @State private var persistenceFailed = false
    @State private var storeURL: URL?
    @State private var importing = false
    @State private var importPreview: AcademyNativeBackup.Preview?
    @State private var exportDocument: AcademyBackupDocument?
    @State private var exporting = false
    @State private var backupNotice: AcademyNativeBackupCopy.Key?
    @State private var importError: AcademyMigrationCopy.Key?
    @State private var importedCount: Int?
    @State private var focusCybersecurity: Bool

    init(preselectingCybersecurity: Bool = false) {
        _focusCybersecurity = State(initialValue: preselectingCybersecurity)
    }

    private var shell: NativeShellLocale {
        NativeShellLocale.resolve(chosenLocale, systemIdentifier: systemLocale.identifier)
    }
    private func migration(_ key: AcademyMigrationCopy.Key) -> String {
        AcademyMigrationCopy.text(key, locale: shell.identifier)
    }

    private func backup(_ key: AcademyNativeBackupCopy.Key) -> String {
        AcademyNativeBackupCopy.text(key, locale: shell.identifier)
    }

    var body: some View {
        Group {
            if let catalogue, let language {
                library(catalogue, language)
                    .environment(\.locale, Locale(identifier: language.locale))
                    .environment(\.layoutDirection, language.locale == "ar" ? .rightToLeft : .leftToRight)
            } else if dataFailed {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .accessibilityHidden(true)
                    Text(migration(.loadFailed))
                    Button(migration(.retry), action: load)
                }
                .padding()
            } else {
                ProgressView()
            }
        }
        .navigationTitle(shell.text(.academy))
        .navigationDestination(for: AcademyRoute.self) { route in
            switch route {
            case .certifications:
                if let catalogue, let language {
                    AcademyCertificationView(index: catalogue, language: language, progress: $progress,
                                             disabled: persistenceFailed, save: save) { lesson in
                        detail(lesson, language)
                    }
                    .environment(\.locale, Locale(identifier: language.locale))
                    .environment(\.layoutDirection, language.locale == "ar" ? .rightToLeft : .leftToRight)
                } else if dataFailed {
                    Button(migration(.retry), action: load)
                } else {
                    ProgressView()
                }
            }
        }
        .task(id: chosenLocale + systemLocale.identifier) { load() }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                guard let catalogue, let storeURL, !persistenceFailed else { return }
                let bytes = try AcademyWebImport.readSelectedFile(url)
                let disk = try AcademyProgress.read(at: storeURL)
                importPreview = try AcademyNativeBackup.plan(bytes, current: disk, catalogue: catalogue)
                importedCount = nil
                backupNotice = nil
            } catch let error as CocoaError where error.code == .userCancelled {
                // A dismissed file picker has no side effect.
            } catch {
                importPreview = nil
                importError = importMessage(error)
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument,
                      contentType: .json, defaultFilename: "vekaid-academy") { result in
            defer { exportDocument = nil }
            switch result {
            case .success: backupNotice = .exported
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { backupNotice = .exportFailed }
            }
        }
        .sheet(isPresented: Binding(get: { importPreview != nil }, set: { if !$0 { importPreview = nil } })) {
            if let preview = importPreview {
                AcademyImportPreview(preview: preview, language: shell, confirm: commitImport, cancel: { importPreview = nil })
            }
        }
        .alert(migration(.importProgress), isPresented: Binding(get: { importError != nil },
              set: { if !$0 { importError = nil } })) {
            Button(migration(.close), role: .cancel) { importError = nil }
        } message: {
            Text(importError.map { migration($0) } ?? "")
        }
    }

    private func library(_ index: AcademyIndex, _ language: AcademyLanguage) -> some View {
        NativeProductCanvas {
            // The active filter comes first: a learner sent here by a suggestion sees at once that
            // the list is filtered and how to see everything (it used to sit below the settings).
            if focusCybersecurity {
                NativeProductGroup(NativeOnboarding.title(.cybersecurity, locale: language.locale)) {
                    Button(language.text("Toutes les ressources")) { focusCybersecurity = false }
                        .buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                        .accessibilityIdentifier("academy-onboarding-clear-focus")
                }
            }
            VStack(alignment: .leading, spacing: 14) {
                Text(shell.text(.academy)).font(.largeTitle.weight(.bold))
                    .foregroundStyle(VEKAIDTheme.onPaper)
                    .accessibilityAddTraits(.isHeader)
                NativeEditorialPhoto(asset: "ApprovedStudent", height: 164)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(VEKAIDTheme.paper, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            reviewSection(language)
            VStack(alignment: .leading, spacing: 0) {
            NavigationLink {
                AcademyCertificationView(index: index, language: language, progress: $progress,
                                         disabled: persistenceFailed, save: save) { lesson in
                    detail(lesson, language)
                }
                .vekaidZoomDestination("academy-certifications", in: academyMotion)
            } label: {
                NativeProductRoute(title: language.text("Parcours certifications"), icon: "checkmark.seal")
                    .vekaidZoomSource("academy-certifications", in: academyMotion)
            }.buttonStyle(NativeEditorialPressStyle())
            NavigationLink {
                AcademyCareerView(items: index.careers, language: language, progress: $progress) { lesson in
                    detail(lesson, language)
                }
                .vekaidZoomDestination("academy-careers", in: academyMotion)
            } label: {
                NativeProductRoute(title: language.text("Parcours métiers"), icon: "point.topleft.down.to.point.bottomright.curvepath")
                    .vekaidZoomSource("academy-careers", in: academyMotion)
            }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-career-library")
            }
            NavigationLink {
                AcademyRoadmapView(progress: $progress, disabled: persistenceFailed || storeURL == nil, save: save)
                    .vekaidZoomDestination("academy-roadmap", in: academyMotion)
            } label: {
                NativeProductRoute(title: language.locale == "fr" ? "Programme · 12 semaines" : "12-week programme", icon: "calendar.badge.checkmark")
                    .vekaidZoomSource("academy-roadmap", in: academyMotion)
            }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-roadmap")
            // A navigation row here spans the entire canvas, not an orphaned
            // third tile with a narrow, hyphenated label.
            let evidenceShell = NativeShellLocale.resolve(language.locale, systemIdentifier: systemLocale.identifier)
            NavigationLink {
                NativeSkillEvidenceView(language: evidenceShell)
            } label: {
                NativeUXRoute(title: NativeSkillEvidenceView.title(evidenceShell), icon: "list.bullet.clipboard")
            }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-evidence-library")
            // Refinement lot 2c: paths above, settings here (progress backup first, then language),
            // study cards below. The backup keeps its place: reachable without scrolling the cards
            // (NativeAcademyMigrationJourneyTests failed once on SDK 26 with the language above it).
            VStack(alignment: .leading, spacing: 14) {
                DisclosureGroup(backup(.title)) {
                    Button { importing = true } label: {
                        Label(migration(.importProgress), systemImage: "square.and.arrow.down")
                    }
                    .disabled(persistenceFailed || storeURL == nil)
                    .accessibilityIdentifier("academy-import-progress")
                    Button(action: prepareExport) {
                        Label(backup(.export), systemImage: "square.and.arrow.up")
                    }
                    .disabled(persistenceFailed || storeURL == nil)
                    .accessibilityIdentifier("academy-export-progress")
                    Text(backup(.instructions)).font(.footnote).foregroundStyle(.secondary)
                    if let backupNotice {
                        Text(backup(backupNotice)).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let importedCount {
                        LabeledContent(migration(.imported), value: importedCount.formatted(.number.locale(shell.locale)))
                            .font(.footnote)
                    }
                }
                Picker(selection: $chosenLocale) {
                    Text(shell.text(.systemLanguage)).tag("")
                    ForEach(index.locales, id: \.self) { tag in
                        Text(Locale(identifier: tag).localizedString(forIdentifier: tag) ?? tag).tag(tag)
                    }
                } label: {
                    Label(language.text("Langue"), systemImage: "globe")
                }.pickerStyle(.menu)
            }
            .padding(14)
            .background(VEKAIDTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            NativeProductGroup(language.text(focusCybersecurity ? "Sécurité" : "Fiche pédagogique")) {
                let results = language.results(query)
                let hits = focusCybersecurity ? results.filter { NativeOnboarding.isCybersecurityLesson($0.id) } : results
                if hits.isEmpty {
                    Text(language.text("Aucun résultat")).foregroundStyle(.secondary)
                }
                LazyVStack(spacing: 10) {
                ForEach(hits) { lesson in
                    NavigationLink {
                        detail(lesson, language)
                            .vekaidZoomDestination("lesson-" + String(lesson.id), in: academyMotion)
                    } label: {
                        HStack(alignment: .center, spacing: 12) {
                            Image(systemName: progress.reviews[lesson.id] != nil ? "checkmark.circle.fill" : "book.closed")
                                .font(.title2.weight(.medium))
                                .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                .frame(width: 32)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 6) {
                            Text(lesson.title).font(.headline)
                                .foregroundStyle(VEKAIDTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(lesson.topic).font(.caption.weight(.semibold))
                                .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                .fixedSize(horizontal: false, vertical: true)
                            // Progress at a glance (refinement lot 4): the state also has a shape, not only words.
                            let studied = progress.reviews[lesson.id] != nil
                            Label(language.text(studied ? "Déjà étudiée" : "À découvrir"),
                                  systemImage: studied ? "checkmark.circle.fill" : "circle.dashed")
                                .font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.forward")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VEKAIDTheme.muted)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                        .vekaidZoomSource("lesson-" + String(lesson.id), in: academyMotion)
                    }.buttonStyle(NativeEditorialPressStyle())
                }
                }
            }

        }
        .scrollContentBackground(.hidden)
        .searchable(text: $query, prompt: Text(language.text("Rechercher une compétence")))
    }

    private func reviewSection(_ language: AcademyLanguage) -> some View {
        let due = progress.due(in: language.lessons)
        let studied = language.lessons.filter { progress.reviews[$0.id] != nil }.count
        return NativeProductGroup(language.text("Session quotidienne")) {
            AcademyReviewCard(due: due.count, studied: studied, total: language.lessons.count, language: language)
            if let next = due.first ?? language.lessons.first {
                NavigationLink {
                    detail(next, language)
                        .vekaidZoomDestination("academy-review", in: academyMotion)
                } label: {
                    NativeUXRoute(title: language.text("Commencer une révision"),
                                  icon: "play.fill", detail: next.title, prominent: true)
                        .vekaidZoomSource("academy-review", in: academyMotion)
                }.buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("academy-primary-review")
            }
            if persistenceFailed {
                Button(language.text("Enregistrement impossible. Réessaie."), action: load)
            }
            Text(language.text("Cours, exercices et révisions hors connexion"))
                .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
        }
    }

    private func detail(_ lesson: AcademyLesson, _ language: AcademyLanguage) -> some View {
        AcademyLessonView(lesson: lesson, language: language, disabled: persistenceFailed) { isCorrect in
            var next = progress
            let review = AcademyReview.answer(correct: isCorrect, prior: next.reviews[lesson.id], now: Date())
            next.reviews[lesson.id] = review
            return save(next) ? review : nil
        }
    }

    private func load() {
        do {
            let index = try AcademyCatalog.index()
            let code = AcademyCatalog.preferredLocale(chosenLocale.isEmpty ? systemLocale.identifier : chosenLocale,
                                                       supported: index.locales)
            let pack = try AcademyCatalog.language(code, index: index)
            catalogue = index
            language = pack
            dataFailed = false
        } catch {
            if catalogue == nil { dataFailed = true }
        }
        do {
            let target = try AcademyProgress.url()
            progress = try AcademyProgress.read(at: target)
            storeURL = target
            persistenceFailed = false
        } catch {
            // Keep the last in-memory data. Never overwrite an unreadable progress file.
            storeURL = nil
            persistenceFailed = true
        }
    }

    private func save(_ next: AcademyProgress) -> Bool {
        guard let storeURL, !persistenceFailed else { return false }
        do {
            try next.write(at: storeURL)
            progress = next
            return true
        } catch {
            persistenceFailed = true
            return false
        }
    }

    private func prepareExport() {
        guard let catalogue, let storeURL, !persistenceFailed else { return }
        backupNotice = nil
        do {
            exportDocument = AcademyBackupDocument(bytes: try AcademyNativeBackup.encode(
                AcademyProgress.read(at: storeURL), catalogue: catalogue
            ))
            exporting = true
        } catch { backupNotice = .exportFailed }
    }

    private func commitImport() {
        guard let preview = importPreview, let storeURL, !persistenceFailed else { return }
        importPreview = nil
        do {
            progress = try preview.commit(at: storeURL)
            if preview.isNative { backupNotice = .restored }
            else { importedCount = preview.reviewAdditions }
        } catch {
            load()
            importError = importMessage(error)
        }
    }

    private func importMessage(_ error: Error) -> AcademyMigrationCopy.Key {
        switch error as? AcademyWebImport.Rejection {
        case .changed: return .stale
        case .size: return .size
        case .format, .curriculum: return .incompatible
        case .duplicate, .inconsistent, .malformed: return .inconsistent
        case nil: return .storage
        }
    }

}

private struct AcademyBackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let bytes: Data

    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents,
              !bytes.isEmpty, bytes.count <= AcademyNativeBackup.maxBytes
        else { throw AcademyWebImport.Rejection.size }
        self.bytes = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

private struct AcademyImportPreview: View {
    let preview: AcademyNativeBackup.Preview
    let language: NativeShellLocale
    let confirm: () -> Void
    let cancel: () -> Void

    private func copy(_ key: AcademyMigrationCopy.Key) -> String {
        AcademyMigrationCopy.text(key, locale: language.identifier)
    }

    var body: some View {
        NavigationStack {
            VEKAIDSignatureList {
                LabeledContent(copy(.adding), value: preview.reviewAdditions.formatted(.number.locale(language.locale)))
                LabeledContent(copy(.kept), value: preview.keptReviews.formatted(.number.locale(language.locale)))
                if preview.isNative {
                    LabeledContent(AcademyNativeBackupCopy.text(.certificationAdditions, locale: language.identifier),
                                   value: preview.certificationAdditions.formatted(.number.locale(language.locale)))
                    LabeledContent(AcademyNativeBackupCopy.text(.certificationKept, locale: language.identifier),
                                   value: preview.keptCertifications.formatted(.number.locale(language.locale)))
                }
                Text(copy(.privacy))
                    .font(.footnote).foregroundStyle(.secondary)
                if preview.hasChanges {
                    Button(copy(.confirm), action: confirm).buttonStyle(.borderedProminent)
                }
            }
            .navigationTitle(copy(.preview))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(copy(.close), action: cancel) } }
        }
        .environment(\.locale, language.locale)
        .environment(\.layoutDirection, language.isRightToLeft ? .rightToLeft : .leftToRight)
    }
}

private struct AcademyReviewCard: View {
    let due, studied, total: Int
    let language: AcademyLanguage
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.dynamicTypeSize) private var type
    private var fraction: Double { min(1, max(0, Double(studied) / Double(max(1, total)))) }
    private var highContrast: Bool { systemContrast == .increased || appContrast }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 16) {
                if !type.isAccessibilitySize {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.18), lineWidth: 7)
                        Circle().trim(from: 0, to: fraction)
                            .stroke(highContrast ? Color.white : VEKAIDTheme.accentSecondary, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(systemReduceMotion || appReduceMotion ? nil : .easeInOut(duration: 0.4), value: fraction)
                        Image(systemName: "books.vertical").font(.title3.weight(.semibold))
                    }
                    .frame(width: 60, height: 60)
                    .accessibilityHidden(true)
                }
                Text(language.label("{n} / {n} étudiées · pas une certification", numbers: [studied, total]))
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(highContrast ? .white : .white.opacity(0.82))
            }
            Text(language.label("{n} fiches à réviser", numbers: [due]))
                .font(.title.weight(.semibold))
            ProgressView(value: Double(studied), total: Double(max(1, total)))
                .tint(VEKAIDTheme.progress)
                .accessibilityHidden(true)
        }
        .foregroundStyle(.white)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            let frame = RoundedRectangle(cornerRadius: 24, style: .continuous)
            frame.fill(LinearGradient(colors: [VEKAIDTheme.Elevation.primary.color, VEKAIDTheme.Elevation.secondary.color],
                                      startPoint: .topLeading, endPoint: .bottomTrailing))
            frame.strokeBorder(.white.opacity(highContrast ? 0.56 : 0.19), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Quiet, high-contrast reading surfaces used only inside Academy's content.
/// The graphite app, navigation and native dock remain unchanged.
private enum AcademyPaper {
    static let canvas = Color(red: 0.94, green: 0.95, blue: 0.96)
    static let ink = Color(red: 0.07, green: 0.09, blue: 0.12)
    static let muted = Color(red: 0.29, green: 0.33, blue: 0.38)
    static let accent = Color(red: 0.15, green: 0.31, blue: 0.53)
    static let border = Color(red: 0.78, green: 0.81, blue: 0.85)
    static let selected = Color(red: 0.86, green: 0.90, blue: 0.96)
    static let correct = Color(red: 0.10, green: 0.39, blue: 0.29)
    static let incorrect = Color(red: 0.58, green: 0.19, blue: 0.20)
}

private struct AcademyPaperList<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        List {
            Group { content() }
                .listRowBackground(Color.white)
                .listRowSeparatorTint(AcademyPaper.border)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AcademyPaper.canvas)
        .foregroundStyle(AcademyPaper.ink)
        .tint(AcademyPaper.accent)
        .environment(\.colorScheme, .light)
    }
}

private struct AcademyPaperSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(title, systemImage: icon)
                .font(.title2.weight(.semibold))
                .foregroundStyle(AcademyPaper.ink)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .foregroundStyle(AcademyPaper.ink)
        .tint(AcademyPaper.accent)
        .environment(\.colorScheme, .light)
    }
}

private struct AcademyLessonView: View {
    let lesson: AcademyLesson
    let language: AcademyLanguage
    let disabled: Bool
    let submit: (Bool) -> AcademyReview?
    @State private var correctFirst = Bool.random()
    @State private var review: AcademyReview?
    @State private var selectedAnswer: Bool?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    @State private var saveFailed = false
    @AccessibilityFocusState private var resultFocused: Bool

    var body: some View {
        NativeProductCanvas {
            AcademyPaperSection(title: language.text("Comprendre"), icon: "book") {
                Text(lesson.topic).font(.subheadline).foregroundStyle(.secondary)
                Text(lesson.explanation).font(.body).lineSpacing(6).textSelection(.enabled)
            }
            AcademyPaperSection(title: language.text("Vérifier"), icon: "questionmark.circle") {
                Text(lesson.question).font(.title2.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                ForEach(correctFirst ? [true, false] : [false, true], id: \.self) { correct in
                    Button {
                        guard review == nil, !disabled, !saveFailed else { return }
                        let result = submit(correct)
                        withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.8)) {
                            selectedAnswer = result == nil ? nil : correct
                            review = result
                            saveFailed = result == nil
                        }
                        resultFocused = true
                    } label: {
                        HStack(alignment: .center, spacing: 12) {
                            Image(systemName: review == nil ? "circle" : (correct ? "checkmark.circle.fill" : (selectedAnswer == correct ? "xmark.circle.fill" : "circle")))
                                .font(.title2)
                                .foregroundStyle(review == nil ? AcademyPaper.muted : (correct ? AcademyPaper.correct : (selectedAnswer == correct ? AcademyPaper.incorrect : AcademyPaper.muted)))
                                .accessibilityHidden(true)
                            Text(correct ? lesson.correct : lesson.incorrect)
                                .font(.body.weight(.medium))
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .foregroundStyle(AcademyPaper.ink)
                        .background(selectedAnswer == correct ? AcademyPaper.selected : AcademyPaper.canvas,
                                    in: RoundedRectangle(cornerRadius: 15))
                        .overlay {
                            if review != nil && (correct || selectedAnswer == correct) {
                                RoundedRectangle(cornerRadius: 15)
                                    .strokeBorder(correct ? AcademyPaper.correct : AcademyPaper.incorrect, lineWidth: 2)
                                    .allowsHitTesting(false)
                            }
                        }
                    }
                    .buttonStyle(NativeEditorialPressStyle(dimsDisabled: review == nil))
                    .accessibilityLabel(correct ? lesson.correct : lesson.incorrect)
                    .accessibilityAddTraits(selectedAnswer == correct ? [.isSelected] : [])
                    .disabled(review != nil || disabled || saveFailed)
                }
                if let review {
                    VStack(alignment: .leading, spacing: 7) {
                        Label(review.correct ? lesson.correct : language.text("À revoir aujourd’hui."),
                              systemImage: review.correct ? "checkmark.circle" : "arrow.clockwise")
                        if !review.correct { Text(lesson.correct) }
                        if review.correct {
                            let days = Int(review.due.timeIntervalSince(review.reviewedAt) / 86_400)
                            let label = language.label("Correct. Prochaine révision dans {n} jour(s).", numbers: [days])
                            // Native translations (lot 2c) cover this sentence: show it, not only a date.
                            let sentenceKey = "Correct. Prochaine révision dans {n} jour(s)."
                            let translated = language.text(sentenceKey) != sentenceKey
                            if language.locale == "fr" || translated {
                                Text(label).foregroundStyle(.secondary)
                            } else {
                                Label(review.due.formatted(.dateTime.day().month().year()
                                    .locale(Locale(identifier: language.locale))), systemImage: "calendar.badge.clock")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AcademyPaper.canvas, in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(review.correct ? AcademyPaper.correct : AcademyPaper.ink)
                    .transition(reduceMotion ? .identity : .move(edge: .bottom).combined(with: .opacity))
                    .accessibilityElement(children: .combine)
                    .accessibilityFocused($resultFocused)
                }
                if saveFailed || disabled {
                    Text(language.text("Enregistrement impossible. Réessaie."))
                        .accessibilityFocused($resultFocused)
                }
            }
            AcademyPaperSection(title: language.text("Pratiquer"), icon: "terminal") {
                Text(lesson.practice).lineSpacing(5).textSelection(.enabled)
            }
            AcademyPaperSection(title: language.text("Source"), icon: "link") {
                if let url = lesson.reference {
                    Link(destination: url) {
                        Label(url.host ?? url.absoluteString, systemImage: "arrow.up.right.square")
                    }
                    Text(language.text("Questions originales non officielles.")).foregroundStyle(.secondary)
                } else {
                    Text(language.text("Source : référentiel universel VEKAID, 25/11/2026 ; exercices pédagogiques complémentaires."))
                        .foregroundStyle(.secondary)
                }
                if lesson.source == "machine" {
                    Text(language.text("Traduction automatique"))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if lesson.source == "fallback" { Text(language.text("Certaines fiches restent en français.")).foregroundStyle(.secondary) }
            }
        }
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        // The answer is felt as well as read: success when right, a gentle warning to review.
        .vekaidAnswerFeedback(correct: review?.correct)
    }
}

private struct AcademyCareerView<LessonDestination: View>: View {
    let items: [AcademyCareer]
    let language: AcademyLanguage
    @Binding var progress: AcademyProgress
    let destination: (AcademyLesson) -> LessonDestination

    var body: some View {
        AcademyPaperList {
            Section(language.text("Choisir un objectif professionnel")) {
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(language.text(item.name)).font(.headline)
                        Text(language.text(item.skills)).font(.subheadline).foregroundStyle(.secondary)
                        Text(language.text(item.practice))
                        NavigationLink {
                            lessons(for: item)
                        } label: {
                            Label(language.text("Explorer les cours"), systemImage: "books.vertical")
                        }
                        .accessibilityIdentifier("academy-career-open-\(item.id)")
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .navigationTitle(language.text("Parcours métiers"))
    }

    private func lessons(for item: AcademyCareer) -> some View {
        AcademyPaperList {
            Section(language.text("Pratiquer")) {
                Text(language.text(item.practice))
            }
            Section(language.text("Explorer les cours")) {
                let lessons = AcademyCareerCurriculum.lessons(for: item, in: language)
                if lessons.isEmpty { Text(language.text("Aucun résultat")).foregroundStyle(.secondary) }
                ForEach(lessons) { lesson in
                    NavigationLink {
                        destination(lesson)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(lesson.title).font(.headline)
                            Text(lesson.topic).font(.caption.weight(.semibold))
                                .foregroundStyle(AcademyPaper.accent)
                            // Progress at a glance (refinement lot 4): the state also has a shape, not only words.
                            let studied = progress.reviews[lesson.id] != nil
                            Label(language.text(studied ? "Déjà étudiée" : "À découvrir"),
                                  systemImage: studied ? "checkmark.circle.fill" : "circle.dashed")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("academy-career-lesson-\(lesson.id)")
                }
            }
        }
        .navigationTitle(language.text(item.name))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AcademyCertificationView<LessonDestination: View>: View {
    enum Filter: String, CaseIterable {
        case all, free, course, verify, paid
        var title: String {
            switch self {
            case .all: return "Toutes les ressources"
            case .free: return "Qualifications et badges gratuits"
            case .course: return "Cours et labs gratuits"
            case .verify: return "À vérifier"
            case .paid: return "Préparation gratuite, examen payant"
            }
        }
        func matches(_ type: String) -> Bool {
            switch self {
            case .all: return true
            case .free: return ["certification", "qualification", "badge"].contains(type)
            default: return rawValue == type
            }
        }
    }

    let index: AcademyIndex
    let language: AcademyLanguage
    @Binding var progress: AcademyProgress
    let disabled: Bool
    let save: (AcademyProgress) -> Bool
    let destination: (AcademyLesson) -> LessonDestination
    @State private var filter = Filter.all
    @State private var query = ""
    // Freeze the result list while editing so row changes cannot disrupt keyboard input.
    @State private var appliedQuery = ""
    @FocusState private var searchFocused: Bool
    @State private var saveFailed = false
    private var filtered: [AcademyCertification] {
        index.certifications.filter { item in
            filter.matches(item.type) && language.matches(appliedQuery, in: [item.id, item.name, item.domain, item.query,
                                                         item.note, language.text(item.note)])
        }.sorted { ($0.priority, $0.id) < ($1.priority, $1.id) }
    }

    var body: some View {
        AcademyPaperList {
            Section {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    let prompt = language.text("Rechercher une certification")
                    TextField(prompt, text: $query)
                        .accessibilityLabel(Text(prompt))
                        .accessibilityIdentifier("academy-certification-search")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .focused($searchFocused)
                        .onSubmit {
                            appliedQuery = query
                            searchFocused = false
                        }
                        .onChange(of: searchFocused) { focused in
                            if !focused { appliedQuery = query }
                        }
                        .onChange(of: query) { value in
                            // Only a cleared field applies at once; edits apply on submit or when focus
                            // leaves, even if the focus state lags behind the first keystroke.
                            if !searchFocused && value.isEmpty { appliedQuery = value }
                        }
                }
                .frame(minHeight: 44)
                Text(language.text("Vérifie les conditions officielles avant inscription. Aucun paiement requis pour utiliser ce répertoire."))
                Text(index.certificationChecked).font(.caption).foregroundStyle(.secondary)
                Picker(language.text("Type"), selection: $filter) {
                    ForEach(Filter.allCases, id: \.self) { option in Text(language.text(option.title)).tag(option) }
                }
                NativeUXCount(value: filtered.count, total: index.certifications.count,
                              locale: Locale(identifier: language.locale))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AcademyPaper.muted)
                    .accessibilityLabel(language.text("Formations, badges et certifications"))
                    .accessibilityIdentifier("academy-certification-result-count")
            }
            Section {
                if filtered.isEmpty { Text(language.text("Aucun résultat")).foregroundStyle(.secondary) }
                ForEach(filtered) { item in
                    card(item)
                    revisionRow(item)
                }
                if saveFailed { Text(language.text("Enregistrement impossible. Réessaie.")) }
            } header: {
                Text(language.text("Formations, badges et certifications")).font(.headline).foregroundStyle(AcademyPaper.ink)
            }
        }
        .navigationTitle(language.text("Certification Center"))
    }

    private func card(_ item: AcademyCertification) -> some View {
        let types = [
            "certification": "Certification gratuite", "qualification": "Qualification pratique",
            "badge": "Badge / attestation de cours", "course": "Cours ou lab gratuit",
            "verify": "Conditions à vérifier", "paid": "Examen payant"
        ]
        return VStack(alignment: .leading, spacing: 9) {
            Text(item.name).font(.headline)
            Text(language.text(types[item.type] ?? "Conditions à vérifier"))
                .font(.caption).foregroundStyle(.secondary)
            Text("\(language.text("Priorité")) \(item.priority.formatted(.number.locale(Locale(identifier: language.locale))))")
                .font(.caption).foregroundStyle(.secondary)
            Text(language.text(item.note))
            Link(destination: item.url) {
                Label(language.text(item.linkKind == "catalogue" ? "Ouvrir le catalogue officiel" : "Ouvrir la formation officielle"),
                      systemImage: "arrow.up.right.square")
            }
            if let preparation = item.preparationURL {
                Link(destination: preparation) {
                    Label(language.text("Ouvrir la formation officielle"), systemImage: "book")
                }.accessibilityIdentifier("academy-certification-training-\(item.id)")
            }
            if let guide = item.studyGuideURL {
                Link(destination: guide) {
                    Label(language.officialExamGuide, systemImage: "list.bullet.clipboard")
                }.accessibilityIdentifier("academy-certification-study-guide-\(item.id)")
            }
            ShareLink(item: item.url)
            Picker(language.text("Progression"), selection: status(for: item.id)) {
                ForEach(AcademyCertificationStatus.allCases, id: \.self) { state in
                    Text(language.text(state.label)).tag(state)
                }
            }
            .disabled(disabled || saveFailed)
            .accessibilityLabel(Text(language.text("Progression") + " " + item.name))
        }
        .buttonStyle(.borderless)
        .padding(.vertical, 6)
    }

    // A real list-row navigation link, separate from the card's progress picker and share link.
    @ViewBuilder private func revisionRow(_ item: AcademyCertification) -> some View {
        let related = AcademyCertificationPractice.lessons(for: item, in: language)
        if related.isEmpty {
            // There may be an official link, but no matching lesson in Academy's own library.
            Label(language.text("Aucun résultat"), systemImage: "book.closed")
                .font(.caption).foregroundStyle(.secondary)
                .accessibilityLabel(language.text("Réviser dans Academy") + " : " + language.text("Aucun résultat"))
        } else {
            NavigationLink {
                AcademyPaperList {
                    Section {
                        Text(item.name).font(.headline)
                        Text(language.text("Questions originales non officielles.")).foregroundStyle(.secondary)
                    }
                    Section(language.text("Fiche pédagogique")) {
                        ForEach(related) { lesson in
                            NavigationLink {
                                destination(lesson)
                            } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(lesson.title).font(.headline)
                                    Text(lesson.topic).font(.subheadline)
                                    Text(language.text(progress.reviews[lesson.id] != nil ? "Déjà étudiée" : "À découvrir"))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .accessibilityIdentifier("academy-certification-lesson-\(lesson.id)")
                        }
                    }
                }
                .navigationTitle(language.text("Réviser dans Academy"))
                .navigationBarTitleDisplayMode(.inline)
            } label: {
                Label(language.text("Réviser dans Academy"), systemImage: "books.vertical")
            }
            .accessibilityIdentifier("academy-certification-review-\(item.id)")
        }
    }

    private func status(for id: String) -> Binding<AcademyCertificationStatus> {
        Binding {
            progress.certifications[id] ?? .todo
        } set: { value in
            var next = progress
            next.certifications[id] = value
            saveFailed = !save(next)
        }
    }
}

private struct AcademyRoadmapView: View {
    @Binding var progress: AcademyProgress
    let disabled: Bool
    let save: (AcademyProgress) -> Bool
    @State private var failed = false
    @State private var expanded: Int?
    @State private var remaining = false

    var body: some View {
        AcademyPaperList {
            Section {
                meter("Formations et ressources", AcademyRoadmap.courses)
                meter("Pratique et bilans", AcademyRoadmap.practice)
                Toggle("Masquer les éléments terminés", isOn: $remaining)
            } footer: {
                Text("Objectif 0 € · Choisir les modules gratuits. Cocher indique un travail terminé, sans délivrer de certification. Certains exercices nécessitent un équipement Apple.")
            }
            if disabled || failed {
                Text("Sauvegarde indisponible. Les liens restent accessibles.").foregroundStyle(.secondary)
            }
            ForEach(AcademyRoadmap.weeks) { week in
                Section {
                    DisclosureGroup(isExpanded: Binding(
                        get: { expanded == week.id },
                        set: { expanded = $0 ? week.id : nil }
                    )) {
                        rows("Formations", week.courses)
                        rows("Pratique et bilan", week.practice)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("S\(week.id) · \(week.dates)").font(.caption).foregroundStyle(.secondary)
                            Text(week.title).font(.headline)
                            meter("Cours", week.courses)
                            meter("Pratique", week.practice)
                        }.padding(.vertical, 6)
                    }.accessibilityIdentifier("academy-week-\(week.id)")
                }
            }
        }
        .navigationTitle("12 semaines")
        .onAppear {
            if expanded == nil {
                expanded = AcademyRoadmap.weeks.first { week in
                    (week.courses + week.practice).contains { progress.certifications[$0.id] != .done }
                }?.id
            }
        }
    }

    private func meter(_ name: String, _ items: [AcademyRoadmap.Item]) -> some View {
        let n = AcademyRoadmap.count(items, in: progress)
        return ProgressView(value: Double(n), total: Double(items.count)) {
            Text("\(name) · \(n)/\(items.count)").font(.subheadline.monospacedDigit())
        }
    }

    @ViewBuilder private func rows(_ name: String, _ items: [AcademyRoadmap.Item]) -> some View {
        let visible = items.filter { !remaining || progress.certifications[$0.id] != .done }
        if !visible.isEmpty {
            Text(name).font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(visible) { item in
                HStack(spacing: 8) {
                    let done = progress.certifications[item.id] == .done
                    Button {
                        var next = progress
                        next.certifications[item.id] = done ? .todo : .done
                        failed = !save(next)
                    } label: {
                        Image(systemName: done ? "checkmark.square.fill" : "square")
                            .font(.title2).frame(width: 44, height: 44)
                    }
                    .buttonStyle(.borderless)
                    .disabled(disabled || failed)
                    .accessibilityLabel(Text(item.title))
                    .accessibilityValue(Text(done ? "Terminé" : "À faire"))
                    .accessibilityIdentifier("academy-check-\(item.id)")
                    if let url = item.url {
                        Link(destination: url) {
                            Text(item.title + " ↗").multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }.buttonStyle(.borderless).accessibilityIdentifier("academy-open-\(item.id)")
                    } else {
                        Text(item.title).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

