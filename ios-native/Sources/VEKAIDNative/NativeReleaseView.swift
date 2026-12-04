import SwiftUI
import UniformTypeIdentifiers

struct NativeReleaseView: View {
    let language: NativeShellLocale
    private func tr(_ key: NativeReleaseCopy.Key) -> String {
        NativeReleaseCopy.text(key, language: language)
    }
    @State private var store: NativeReleaseStore?
    @State private var records: [NativeReleaseEntry] = []
    @State private var choosing = false
    @State private var preview: NativeReleaseChecklist.Preview?
    @State private var reading = false
    @State private var notice: String?

    var body: some View {
        List {
            Section {
                Text(tr(.steps))
                Text(tr(.introduction))
                    .foregroundStyle(.secondary)
                Button(tr(.importWeb)) { choosing = true }
                    .disabled(store == nil || reading)
                if reading { ProgressView() }
                if let notice { Text(notice).foregroundStyle(.secondary) }
            }
            if store != nil {
                Section(tr(.checklist)) {
                    ForEach(NativeReleaseCheck.allCases) { check in
                        let copy = NativeReleaseCopy.check(check, language: language)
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
            notice = tr(.imported)
        } catch { failure() }
    }

    private func failure() {
        notice = tr(.failure)
    }
}

struct NativeStudioView: View {
    let language: NativeShellLocale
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
        List {
            Section(tr(.studioSection)) {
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
