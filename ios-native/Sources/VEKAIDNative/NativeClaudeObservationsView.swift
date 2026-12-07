import SwiftUI
import UniformTypeIdentifiers

struct NativeClaudeObservationsView: View {
    let language: NativeShellLocale
    @State private var observation: NativeClaudeObservations?
    @State private var state: NativeClaudeObservations.Status?
    @State private var query = ""
    @State private var choosing = false
    @State private var reading = false
    @State private var refusal = false

    private func tr(_ key: NativeClaudeObservationsCopy.Key) -> String {
        NativeClaudeObservationsCopy.text(key, language)
    }

    var body: some View {
        VEKAIDSignatureList {
            Section {
                Text(tr(.introduction))
                    .foregroundStyle(.secondary)
                Button(tr(.importReport)) { choosing = true }
                    .disabled(reading)
                    .accessibilityIdentifier("claude-observations-import")
                if reading { ProgressView() }
                if refusal {
                    Text(tr(.invalid))
                        .foregroundStyle(.secondary)
                }
                if let observation {
                    LabeledContent(tr(.observedAt), value: observation.observedAt.formatted(.dateTime.year().month().day().hour().minute().locale(language.locale)))
                    Picker(tr(.reportedStatus), selection: $state) {
                        Text(tr(.all)).tag(NativeClaudeObservations.Status?.none)
                        ForEach(NativeClaudeObservations.Status.allCases, id: \.self) { item in
                            Text(title(item)).tag(Optional(item))
                        }
                    }
                    Button(tr(.clear), role: .destructive) {
                        self.observation = nil
                        state = nil
                        query = ""
                        refusal = false
                    }.disabled(reading)
                } else {
                    Text(tr(.noReport))
                        .foregroundStyle(.secondary)
                }
            }
            if let observation {
                VEKAIDSection(tr(.sessions)) {
                    let rows = observation.filtered(search: query, state: state, locale: language.locale)
                    if rows.isEmpty { Text(tr(.noResults)).foregroundStyle(.secondary) }
                    ForEach(rows) { row in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(verbatim: row.title).font(.headline)
                            Text(title(row.state)).font(.subheadline)
                            Text(source(row.source)).font(.caption).foregroundStyle(.secondary)
                            Text(verbatim: row.purpose)
                            field(tr(.benefit), row.benefit)
                            field(tr(.reportedState), row.status)
                            field(tr(.evidence), row.verified)
                            field(tr(.nextNotRun), row.next)
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
        }
        .searchable(text: $query, prompt: Text(tr(.search)))
        .navigationTitle(tr(.title))
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            refusal = false
            let prior = observation?.observedAt
            Task { @MainActor in
                defer { reading = false }
                do {
                    let report = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        let bytes = try NativeLocalLiveReportStore.readBounded(url, maxBytes: NativeClaudeObservations.maxBytes)
                        return try NativeClaudeObservations.decode(bytes, previous: prior)
                    }.value
                    observation = report
                    state = nil
                    query = ""
                } catch { refusal = true }
            }
        }
    }

    private func field(_ label: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(verbatim: body)
        }
    }

    private func title(_ status: NativeClaudeObservations.Status) -> String {
        NativeClaudeObservationsCopy.status(status, language)
    }

    private func source(_ source: NativeClaudeObservations.Source) -> String {
        NativeClaudeObservationsCopy.source(source, language)
    }
}
