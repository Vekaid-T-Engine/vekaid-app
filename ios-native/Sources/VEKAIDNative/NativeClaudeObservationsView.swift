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

    private func tr(_ french: String, _ english: String) -> String {
        language.identifier == "fr" ? french : english
    }

    var body: some View {
        List {
            Section {
                Text(tr("Rapport historique en lecture seule. Pas de connexion à Claude ni de commande envoyée.",
                        "Read-only historical report. No connection to Claude and no commands sent."))
                    .foregroundStyle(.secondary)
                Button(tr("Importer un rapport Claude", "Import a Claude report")) { choosing = true }
                    .disabled(reading)
                    .accessibilityIdentifier("claude-observations-import")
                if reading { ProgressView() }
                if refusal {
                    Text(tr("Rapport invalide ou antérieur. L’observation affichée est conservée.",
                            "Invalid or older report. The displayed observation has been kept."))
                        .foregroundStyle(.secondary)
                }
                if let observation {
                    LabeledContent(tr("Observé le", "Observed at"), value: observation.observedAt.formatted())
                    Picker(tr("Statut déclaré", "Reported status"), selection: $state) {
                        Text(tr("Tous", "All")).tag(NativeClaudeObservations.Status?.none)
                        ForEach(NativeClaudeObservations.Status.allCases, id: \.self) { item in
                            Text(title(item)).tag(Optional(item))
                        }
                    }
                    Button(tr("Retirer de l’affichage", "Clear from view"), role: .destructive) {
                        self.observation = nil
                        state = nil
                        query = ""
                        refusal = false
                    }.disabled(reading)
                } else {
                    Text(tr("Aucun rapport importé.", "No report imported."))
                        .foregroundStyle(.secondary)
                }
            }
            if let observation {
                Section(tr("Sessions observées", "Observed sessions")) {
                    let rows = observation.filtered(search: query, state: state, locale: language.locale)
                    if rows.isEmpty { Text(tr("Aucun résultat.", "No results.")).foregroundStyle(.secondary) }
                    ForEach(rows) { row in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(verbatim: row.title).font(.headline)
                            Text(title(row.state)).font(.subheadline)
                            Text(source(row.source)).font(.caption).foregroundStyle(.secondary)
                            Text(verbatim: row.purpose)
                            field(tr("Utilité", "Benefit"), row.benefit)
                            field(tr("État rapporté", "Reported state"), row.status)
                            field(tr("Éléments rapportés", "Reported evidence"), row.verified)
                            field(tr("Suite indiquée, non exécutée", "Reported next step, not executed"), row.next)
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
        }
        .searchable(text: $query, prompt: Text(tr("Chercher une session", "Search observations")))
        .navigationTitle(tr("Sessions Claude", "Claude sessions"))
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
        switch status {
        case .stoppedLimit: tr("Limite signalée", "Limit reported")
        case .waitingUser: tr("Intervention signalée", "User action reported")
        case .notVerified: tr("Non vérifié", "Unverified")
        case .workingReported: tr("Déclaré en cours", "Reported in progress")
        case .completedReported: tr("Déclaré terminé", "Reported complete")
        }
    }

    private func source(_ source: NativeClaudeObservations.Source) -> String {
        switch source {
        case .userScreenshot: tr("Source déclarée : capture utilisateur", "Reported source: user screenshot")
        case .manualExport: tr("Source déclarée : export manuel", "Reported source: manual export")
        case .githubReport: tr("Source déclarée : rapport GitHub", "Reported source: GitHub report")
        }
    }
}
