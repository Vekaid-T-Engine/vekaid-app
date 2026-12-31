import SwiftUI
import UniformTypeIdentifiers
#if canImport(UIKit)
import UIKit
#endif

struct NativeReleaseView: View {
    let language: NativeShellLocale
    private func tr(_ key: NativeReleaseCopy.Key) -> String {
        NativeReleaseCopy.text(key, language: language)
    }
    @State private var store: NativeReleaseStore?
    @State private var records: [NativeReleaseEntry] = []
    private enum ImportSource { case web, native }
    @State private var importSource = ImportSource.web
    @State private var exporting = false
    @State private var exportDocument: ReleaseBackupDocument?
    @State private var choosing = false
    @State private var preview: NativeReleaseChecklist.Preview?
    @State private var reading = false
    @State private var notice: String?
    @State private var reviewDraft = NativeReleaseReviewDraft()
    @State private var pendingOnly = false
    @Namespace private var releaseGlassNamespace
    @State private var lastCompleted: NativeReleaseCheck?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                NativeEditorialPhoto(asset: "ApprovedSilver", height: 126)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                if store != nil {
                    NavigationLink {
                        NativeReleaseReviewLog(language: language, checked: records.filter { $0.status == .done }.count, total: NativeReleaseCheck.allCases.count, draft: $reviewDraft)
                    } label: {
                        NativeProductRoute(title: language.identifier == "fr" ? "Préparer une livraison" : "Prepare a release", icon: "list.clipboard", detail: language.identifier == "fr" ? "Projet, étapes, preuves et historique des versions" : "Project, stages, evidence and release history")
                    }.buttonStyle(NativeEditorialPressStyle())
                }
                VEKAIDPanel {
                    VStack(alignment: .leading, spacing: 14) {
                        Image(systemName: "checklist")
                            .font(.title2.weight(.medium))
                            .accessibilityHidden(true)
                        Text(tr(.steps))
                            .font(.title2.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(tr(.introduction))
                            .font(.subheadline)
                            .foregroundStyle(VEKAIDTheme.muted)
                        if store != nil {
                            let total = NativeReleaseCheck.allCases.count
                            let completed = NativeReleaseCheck.allCases.filter { check in
                                records.contains { $0.id == check && $0.status == .done }
                            }.count
                            HStack {
                                Text(tr(.checklist)).font(.subheadline.weight(.medium))
                                Spacer(minLength: 8)
                                NativeUXCount(value: completed, total: total, locale: language.locale)
                                    .font(.headline)
                            }
                            HStack(spacing: 4) {
                                ForEach(0..<total, id: \.self) { index in
                                    Capsule()
                                        .fill(index < completed ? VEKAIDTheme.accessibleAccent : VEKAIDTheme.metallicHighlight.opacity(0.24))
                                        .frame(height: 10)
                                }
                            }
                            .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82), value: completed)
                            .accessibilityHidden(true)
                            if let next = NativeReleaseCheck.allCases.first(where: { check in
                                !records.contains { $0.id == check && $0.status == .done }
                            }) {
                                let item = NativeReleaseCopy.check(next, language: language)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(language.text(.nextAction)).font(.caption.weight(.semibold))
                                        .foregroundStyle(VEKAIDTheme.muted)
                                    Text(item.title).font(.headline)
                                    Text(item.detail).font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                                    Text(NativeCodeRuleBook.text("Effectue la vérification dans ton projet avant de la cocher ; VEKAID ne l’effectue pas automatiquement.", "Perform the check in your project before marking it; VEKAID does not perform it automatically.", locale: language.identifier))
                                        .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                                    Button {
                                        withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.85)) {
                                            status(next).wrappedValue = true
                                        }
                                    } label: {
                                        NativeUXRoute(title: NativeCodeRuleBook.text("Marquer comme vérifié", "Mark as checked", locale: language.identifier), icon: "checkmark", prominent: true)
                                    }.buttonStyle(NativeEditorialPressStyle())
                                    .accessibilityIdentifier("release-next-complete")
                                }
                                .padding(.top, 5)
                                .id(next)
                                .transition(reduceMotion ? .identity : .opacity.combined(with: .offset(y: 8)))
                            } else if total > 0 {
                                Label(language.text(.completedStatus), systemImage: "checkmark.seal.fill")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                    .accessibilityIdentifier("release-all-complete")
                                    .transition(reduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.94)))
                            }
                            if let check = lastCompleted {
                                HStack(alignment: .center, spacing: 10) {
                                    Text(NativeReleaseCopy.check(check, language: language).title)
                                        .font(.subheadline.weight(.medium))
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                    Button(NativeUXText.undo(language.identifier)) {
                                        status(check).wrappedValue = false
                                    }
                                    .vekaidSystemAction(emphasis: .quiet)
                                    .accessibilityIdentifier("release-undo-completion")
                                }
                                .padding(10)
                                .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 14))
                            }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text(NativeCodeRuleBook.text("Importe une checklist JSON exportée de VEKAID Web, ou ta sauvegarde native, puis vérifie l’aperçu. Exporte ta progression pour conserver une copie locale.", "Import a JSON checklist exported from VEKAID Web or your native backup, then review the preview. Export your progress to keep a local copy.", locale: language.identifier))
                        .font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                    Button { choose(.web) } label: {
                        Label(tr(.importWeb), systemImage: "square.and.arrow.down")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .vekaidSystemAction(emphasis: .primary)
                    .disabled(store == nil || reading)
                    Button { choose(.native) } label: {
                        Label(backupCopy(.importFile), systemImage: "doc.badge.plus")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .vekaidSystemAction(emphasis: .secondary)
                    .disabled(store == nil || reading)
                    .accessibilityIdentifier("release-backup-import")
                    Button(action: prepareExport) {
                        Label(backupCopy(.export), systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .vekaidSystemAction(emphasis: .secondary)
                    .disabled(store == nil || reading)
                    .accessibilityIdentifier("release-backup-export")
                    Text(NativeCodeRuleBook.text("La sauvegarde exportée ne contient que la checklist et ses dates, jamais les notes de recette.", "The exported backup contains only the checklist and its dates, never review notes.", locale: language.identifier))
                        .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                    if reading { ProgressView() }
                    if let notice { Text(notice).foregroundStyle(VEKAIDTheme.muted) }
                }
                if store != nil {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(tr(.checklist))
                            .font(.title2.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        VEKAIDGlassGroup {
                        HStack(spacing: 8) {
                            Button {
                                withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.85)) { pendingOnly = false }
                            } label: { NativeUXChip(title: NativeUXText.all(language.identifier), selected: !pendingOnly, glassNamespace: releaseGlassNamespace) }
                            .buttonStyle(NativeEditorialPressStyle())
                            Button {
                                withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.85)) { pendingOnly = true }
                            } label: { NativeUXChip(title: language.text(.activeStatus), selected: pendingOnly, glassNamespace: releaseGlassNamespace) }
                            .buttonStyle(NativeEditorialPressStyle())
                        }
                        }
                        VEKAIDPanel {
                            VStack(alignment: .leading, spacing: 16) {
                                let checks = NativeReleaseCheck.allCases.filter { check in
                                    !pendingOnly || !records.contains { $0.id == check && $0.status == .done }
                                }
                                ForEach(checks) { check in
                                    let copy = NativeReleaseCopy.check(check, language: language)
                                    Toggle(isOn: status(check)) {
                                        VStack(alignment: .leading, spacing: 5) {
                                            Text(copy.title).font(.headline)
                                            Text(copy.detail).font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                                        }
                                        .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .frame(minHeight: 48)
                                    .accessibilityIdentifier("release-check-\(check.rawValue)")
                                    if check != checks.last {
                                        Divider().overlay(.white.opacity(0.08))
                                    }
                                }
                                if checks.isEmpty {
                                    Label(language.text(.completedStatus), systemImage: "checkmark.circle.fill")
                                        .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                }
                            }
                        }
                    }
                }
            }
            .padding(VEKAIDTheme.pageInset)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background { VEKAIDAtmosphere() }
        .navigationTitle(language.identifier == "fr" ? "Livraison et visibilité" : "Release & Discover")
        .task {
            guard store == nil else { return }
            do {
                let storage = try NativeReleaseStore.appStore()
                records = try storage.load()
                store = storage
            } catch { failure() }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            notice = nil
            let baseline = records
            let source = importSource
            Task { @MainActor in
                defer { reading = false }
                do {
                    preview = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        let data = try AcademyWebImport.readSelectedFile(url)
                        switch source {
                        case .web: return try NativeReleaseChecklist.plan(data, local: baseline)
                        case .native: return try NativeReleaseChecklist.planNative(data, local: baseline)
                        }
                    }.value
                } catch { failure() }
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .json,
                      defaultFilename: "vekaid-release-checklist") { result in
            defer { exportDocument = nil }
            switch result {
            case .success: notice = backupCopy(.exported)
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { notice = backupCopy(.exportFailed) }
            }
        }
        .confirmationDialog(tr(.importPreview),
                            isPresented: Binding(get: { preview != nil }, set: { if !$0 { preview = nil } }),
                            titleVisibility: .visible, presenting: preview) { plan in
            if !plan.added.isEmpty {
                Button(tr(.addChecks)) { apply(plan) }
            }
            Button(tr(.close), role: .cancel) { preview = nil }
        } message: { plan in
            Text(NativeReleaseCopy.preview(added: plan.added.count, kept: plan.kept, language: language))
        }
    }

    private func backupCopy(_ key: NativeReleaseBackupCopy.Key) -> String {
        NativeReleaseBackupCopy.text(key, language)
    }

    private func choose(_ source: ImportSource) {
        importSource = source
        choosing = true
    }

    private func prepareExport() {
        guard let store else { return }
        do {
            let bytes = try NativeReleaseChecklist.encodeBackup(store.load())
            exportDocument = ReleaseBackupDocument(bytes: bytes)
            exporting = true
            notice = nil
        } catch { notice = backupCopy(.exportFailed) }
    }

    private func status(_ check: NativeReleaseCheck) -> Binding<Bool> {
        Binding(get: { records.first { $0.id == check }?.status == .done }, set: { value in
            guard let store else { return }
            do {
                let next = try NativeReleaseChecklist.set(check, done: value, entries: store.load())
                try store.save(next)
                withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82)) {
                    records = next
                    lastCompleted = value ? check : nil
                    notice = nil
                }
                #if canImport(UIKit)
                if value { UISelectionFeedbackGenerator().selectionChanged() }
                #endif
            } catch { failure() }
        })
    }

    private func apply(_ plan: NativeReleaseChecklist.Preview) {
        defer { preview = nil }
        guard let store else { return }
        do {
            let next = try plan.apply(to: store.load())
            try store.save(next)
            records = next
            lastCompleted = nil
            notice = tr(.imported)
        } catch { failure() }
    }

    private func failure() {
        notice = tr(.failure)
    }
}

private struct ReleaseBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws { throw CocoaError(.fileReadNoPermission) }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

struct NativeStudioView: View {
    let language: NativeShellLocale
    /// The user's missions. Commercial app: the four cards are the user's own projects of each kind.
    var store: NativeStudioMissions? = nil
    var profile: NativeLearnerProfile? = nil
    private var orderedKinds: [NativeStudioKind] {
        switch profile {
        case .some(.technician): return [.image, .voice, .video, .shortform]
        case .some(.developer): return [.video, .shortform, .image, .voice]
        case .some(.itPro): return [.voice, .video, .image, .shortform]
        case .some(.cyberSwitch): return [.video, .image, .voice, .shortform]
        case .some(.student): return [.shortform, .voice, .image, .video]
        case .some(.beginner), nil: return [.image, .shortform, .voice, .video]
        }
    }
    private var rolePurpose: String {
        let fr = language.identifier == "fr"
        switch profile {
        case .some(.technician): return fr ? "Documente tes diagnostics par captures et narrations." : "Document diagnostics with screenshots and narration."
        case .some(.developer): return fr ? "Prépare une démonstration produit ou un tutoriel technique." : "Prepare a product demo or technical tutorial."
        case .some(.itPro): return fr ? "Prépare une présentation de projet et des procédures." : "Prepare project presentations and procedures."
        case .some(.cyberSwitch): return fr ? "Présente une analyse ou un retour d’expérience sur des données autorisées." : "Present an analysis or incident review using authorized data."
        case .some(.student): return fr ? "Crée une fiche visuelle ou une présentation de projet." : "Create a visual study guide or project presentation."
        case .some(.beginner), nil: return fr ? "Transforme une idée en image, scénario ou narration." : "Turn an idea into an image, script or narration."
        }
    }
    @Environment(\.dynamicTypeSize) private var type
    private func tr(_ key: NativeReleaseCopy.Key) -> String {
        NativeReleaseCopy.text(key, language: language)
    }
    private var routes: [(name: String, query: String, detail: String, icon: String)] {
        [
            ("Image Studio", "Image Studio", tr(.imageDetail), "photo"),
            ("AI Video Factory", "AI Video Factory", tr(.videoDetail), "film"),
            ("Shortform Studio", "Shortform Studio", tr(.shortformDetail), "rectangle.stack"),
            (tr(.voiceName), "voix", tr(.voiceDetail), "waveform")
        ]
    }
    var body: some View {
        NativeProductCanvas {
                // The navigation bar already shows the large "Studio" title; this line describes
                // the screen instead of competing with it as a second large title.
                Text(tr(.studioSection))
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(VEKAIDTheme.ink)
                NativeEditorialPhoto(asset: "ApprovedMetal", height: 164)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                if !NativeInternalSpace.isAvailable {
                    Text(rolePurpose)
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                // Internal app: the original cards, on the owner's project catalogue (perimeter C).
                if NativeInternalSpace.isAvailable {
                ForEach(routes.indices, id: \.self) { index in
                    let route = routes[index]
                    NavigationLink {
                        NativeEcosystemView(language: language, initialQuery: route.query)
                    } label: {
                        VEKAIDPanel(.quiet) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .firstTextBaseline, spacing: 10) {
                                    Image(systemName: route.icon)
                                        .font(.title3.weight(.medium))
                                        .frame(minWidth: 26)
                                        .accessibilityHidden(true)
                                    Text(route.name).font(.title3.weight(.semibold))
                                    Spacer(minLength: 8)
                                    Image(systemName: "chevron.forward")
                                        .font(.caption.weight(.semibold))
                                        .accessibilityHidden(true)
                                }
                                Text(route.detail)
                                    .font(.subheadline)
                                    .foregroundStyle(VEKAIDTheme.muted)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                } else if let store {
                    // A creative workspace is a visual index, not another settings list.
                    let columns = type.isAccessibilitySize
                        ? [GridItem(.flexible(), spacing: 12)]
                        : [GridItem(.adaptive(minimum: 146), spacing: 12)]
                    if let featured = orderedKinds.first {
                        NavigationLink {
                            NativeClientStudioView(kind: featured, language: language, store: store)
                        } label: {
                            NativeProductTile(title: featured.name(language), icon: featured.icon,
                                              detail: featured.detail(language) + " · " +
                                                featured.missions(in: store.missions).count.formatted(.number.locale(language.locale)),
                                              prominent: true)
                        }.buttonStyle(.plain).accessibilityIdentifier("native-studio-kind-\(featured.rawValue)")
                    }
                    LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                        ForEach(Array(orderedKinds.dropFirst())) { kind in
                            NavigationLink {
                                NativeClientStudioView(kind: kind, language: language, store: store)
                            } label: {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Image(systemName: kind.icon)
                                            .font(.largeTitle.weight(.light))
                                            .foregroundStyle(VEKAIDTheme.accentSecondary)
                                            .accessibilityHidden(true)
                                        Spacer(minLength: 6)
                                        Text(kind.missions(in: store.missions).count.formatted(.number.locale(language.locale)))
                                            .font(.headline.monospacedDigit())
                                            .foregroundStyle(VEKAIDTheme.muted)
                                    }
                                    Text(kind.name(language)).font(.headline)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(kind.detail(language))
                                        .font(.subheadline)
                                        .foregroundStyle(VEKAIDTheme.muted)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                    Image(systemName: "arrow.forward")
                                        .font(.subheadline.weight(.semibold))
                                        .accessibilityHidden(true)
                                }
                                .padding(15)
                                .frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading)
                                .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: VEKAIDTheme.corner))
                                .foregroundStyle(VEKAIDTheme.ink)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("native-studio-kind-\(kind.rawValue)")
                        }
                    }

                }
                // A navigation row, styled like the rows above: a filled paper surface reads as the
                // screen's primary action, which opening another screen is not.
                NavigationLink { NativeReleaseView(language: language) } label: {
                    VEKAIDPanel(.quiet) {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: "checklist")
                                .font(.title3.weight(.medium))
                                .frame(minWidth: 26)
                                .accessibilityHidden(true)
                            Text(verbatim: language.identifier == "fr" ? "Livraison et visibilité" : "Release & Discover").font(.title3.weight(.semibold))
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.forward")
                                .font(.caption.weight(.semibold))
                                .accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(.plain)
        }
        .background { VEKAIDAtmosphere() }
        .navigationTitle("Studio")
    }
}
