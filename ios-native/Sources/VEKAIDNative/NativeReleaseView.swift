import SwiftUI
import UniformTypeIdentifiers

struct NativeReleaseView: View {
    let language: NativeShellLocale
    private var fr: Bool { language.identifier == "fr" }
    @State private var store: NativeReleaseStore?
    @State private var records: [NativeReleaseEntry] = []
    @State private var choosing = false
    @State private var preview: NativeReleaseChecklist.Preview?
    @State private var reading = false
    @State private var notice: String?

    var body: some View {
        List {
            Section {
                Text("Build → Test → Secure → Deploy → Discover → Prove")
                Text(fr ? "Suivi manuel sur cet appareil. Vérifie les services externes avant de cocher." :
                          "Manual checklist on this device. Verify external services before marking them done.")
                    .foregroundStyle(.secondary)
                Button(fr ? "Importer la checklist du Web" : "Import Web checklist") { choosing = true }
                    .disabled(store == nil || reading)
                if reading { ProgressView() }
                if let notice { Text(notice).foregroundStyle(.secondary) }
            }
            if store != nil {
                Section(fr ? "Checklist de livraison" : "Release checklist") {
                    ForEach(NativeReleaseCheck.allCases) { check in
                        let copy = check.copy(french: fr)
                        Toggle(isOn: status(check)) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(copy.title).font(.headline)
                                Text(copy.detail).font(.footnote).foregroundStyle(.secondary)
                            }
                        }.accessibilityIdentifier("release-check-\(check.rawValue)")
                    }
                }
            }
        }
        .navigationTitle("Release & Discover")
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
            Task { @MainActor in
                defer { reading = false }
                do {
                    preview = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        return try NativeReleaseChecklist.plan(AcademyWebImport.readSelectedFile(url), local: baseline)
                    }.value
                } catch { failure() }
            }
        }
        .confirmationDialog(fr ? "Aperçu de l’import" : "Import preview",
                            isPresented: Binding(get: { preview != nil }, set: { if !$0 { preview = nil } }),
                            titleVisibility: .visible, presenting: preview) { plan in
            if !plan.added.isEmpty {
                Button(fr ? "Ajouter les vérifications" : "Add checks") { apply(plan) }
            }
            Button(fr ? "Fermer" : "Close", role: .cancel) { preview = nil }
        } message: { plan in
            Text(fr ? "\(plan.added.count) à ajouter, \(plan.kept) conservée(s)." :
                       "\(plan.added.count) to add, \(plan.kept) kept.")
        }
    }

    private func status(_ check: NativeReleaseCheck) -> Binding<Bool> {
        Binding(get: { records.first { $0.id == check }?.status == .done }, set: { value in
            guard let store else { return }
            do {
                let next = try NativeReleaseChecklist.set(check, done: value, entries: store.load())
                try store.save(next)
                records = next
                notice = nil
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
            notice = fr ? "Import terminé ; la checklist locale reste prioritaire." :
                          "Import complete; existing local checks were kept."
        } catch { failure() }
    }

    private func failure() {
        notice = fr ? "Opération impossible. Aucune vérification enregistrée n’a été modifiée." :
                      "Could not finish. No saved checks were changed."
    }
}

struct NativeStudioView: View {
    let language: NativeShellLocale
    private var fr: Bool { language.identifier == "fr" }
    private var routes: [(name: String, query: String, detail: String, icon: String)] {
        [
            ("Image Studio", "Image Studio", fr ? "Briefs, références, variantes, retouche et QA visuel." : "Briefs, references, variants, retouching and visual QA.", "photo"),
            ("AI Video Factory", "AI Video Factory", fr ? "Préparation et traitement technique vidéo." : "Video preparation and processing.", "film"),
            ("Shortform Studio", "Shortform Studio", fr ? "Script, storyboard, direction créative." : "Scripts, storyboards and creative direction.", "rectangle.stack"),
            (fr ? "Voix & audio" : "Voice and audio", "voix", fr ? "Voix, narration et assets sonores." : "Voice, narration and sound assets.", "waveform")
        ]
    }
    var body: some View {
        List {
            Section(fr ? "Création visuelle & média" : "Visual and media projects") {
                ForEach(routes.indices, id: \.self) { index in
                    let route = routes[index]
                    NavigationLink {
                        NativeEcosystemView(language: language, initialQuery: route.query)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Label(route.name, systemImage: route.icon).font(.headline)
                            Text(route.detail).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section {
                NavigationLink { NativeReleaseView(language: language) } label: {
                    Label("Release & Discover", systemImage: "checklist")
                }
            }
        }
        .navigationTitle("Studio")
    }
}
