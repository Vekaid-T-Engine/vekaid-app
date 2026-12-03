import SwiftUI
import UniformTypeIdentifiers

struct NativeLocalLiveReportView: View {
    @AppStorage(NativeShellLocale.preferenceKey) private var selection = ""
    @Environment(\.locale) private var locale
    @State private var choosing = false
    @State private var reading = false
    @State private var loaded = false
    @State private var report: NativeLocalLiveReport?
    @State private var pending: NativeLocalLiveReport?
    @State private var clearing = false
    @State private var feedback: String?

    private var fr: Bool {
        NativeShellLocale.resolve(selection, systemIdentifier: locale.identifier).identifier == "fr"
    }
    private func tr(_ french: String, _ english: String) -> String { fr ? french : english }

    var body: some View {
        List {
            Section {
                Text(tr("Rapport importé depuis Fichiers. Il reste sur cet iPhone et ne se connecte pas au PC.",
                        "Import from Files. This report stays on this iPhone and does not connect to your PC."))
                    .foregroundStyle(.secondary)
                Button(tr("Choisir un fichier JSON", "Choose a JSON file")) { choosing = true }
                    .disabled(reading || !loaded)
                    .accessibilityIdentifier("live-report-import")
                if reading { ProgressView() }
                if let feedback { Text(feedback).font(.footnote) }
                if report != nil {
                    Button(tr("Effacer la copie locale", "Clear local copy"), role: .destructive) { clearing = true }
                        .disabled(reading)
                }
            }
            if let report {
                Section(tr("Observation importée", "Imported observation")) {
                    TimelineView(.periodic(from: .now, by: 10)) { context in
                        VStack(alignment: .leading) {
                            if let date = report.observedAt { Text(date.formatted()) }
                            Text(report.isStale(at: context.date)
                                 ? tr("Ancienne · ne reflète pas l’état actuel", "Older · not the current state")
                                 : tr("Récente · pas en direct", "Recent · not live"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Section(tr("Matériel", "Hardware")) {
                    ForEach(NativeLocalLiveReport.metrics, id: \.self) { metric in
                        LabeledContent(metricTitle(metric)) {
                            if let value = report.hardware[metric] {
                                Text(value.formatted(.number.precision(.fractionLength(0...2))) +
                                     (metric == "gpu_temperature_c" ? " °C" : " %")).monospacedDigit()
                            } else { Text("—") }
                        }
                    }
                }
                Section(tr("Observations des outils", "Tool observations")) {
                    ForEach(report.providers, id: \.id) { row in
                        VStack(alignment: .leading) {
                            Text(row.id.title).font(.headline)
                            Text(stateTitle(row.state)).foregroundStyle(.secondary)
                            if let usage = row.used_percent {
                                Text(tr("Dernière utilisation :", "Last usage:") + " " + usage.formatted() + " %")
                            }
                            if let reset = row.reset_at.flatMap(NativeLocalLiveReport.parseDate) {
                                Text(tr("Renouvellement annoncé :", "Reported reset:") + " " + reset.formatted())
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(tr("Rapport Windows", "Windows report"))
        .task {
            do {
                report = try NativeLocalLiveReportStore.appStore().load()
                loaded = true
            } catch { failure() }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            feedback = nil
            let previous = report
            Task { @MainActor in
                defer { reading = false }
                do {
                    pending = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        return try NativeLocalLiveReport.decode(NativeLocalLiveReportStore.readBounded(url), previous: previous)
                    }.value
                } catch { failure() }
            }
        }
        .confirmationDialog(tr("Importer cette observation ?", "Import this observation?"),
                            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible, presenting: pending) { next in
            Button(tr("Enregistrer sur cet iPhone", "Save on this iPhone")) {
                do { report = try NativeLocalLiveReportStore.appStore().apply(next) }
                catch { failure() }
            }
            Button(tr("Annuler", "Cancel"), role: .cancel) {}
        } message: { next in
            Text(next.observedAt?.formatted() ?? "")
        }
        .confirmationDialog(tr("Effacer la copie sur cet iPhone ?", "Clear the copy on this iPhone?"),
                            isPresented: $clearing, titleVisibility: .visible) {
            Button(tr("Effacer le rapport", "Clear report"), role: .destructive) {
                do {
                    try NativeLocalLiveReportStore.appStore().clear()
                    report = nil
                    feedback = nil
                } catch { failure() }
            }
            Button(tr("Annuler", "Cancel"), role: .cancel) {}
        }
    }

    private func failure() {
        feedback = tr("Rapport illisible, plus ancien ou indisponible. Aucune donnée enregistrée n’a été modifiée.",
                      "Report unreadable, older or unavailable. No saved data was changed.")
    }

    private func metricTitle(_ metric: String) -> String {
        switch metric {
        case "cpu_percent": "CPU"
        case "ram_percent": "RAM"
        case "gpu_percent": "GPU"
        case "gpu_temperature_c": tr("Température GPU", "GPU temperature")
        case "vram_percent": "VRAM"
        default: tr("Stockage", "Storage")
        }
    }

    private func stateTitle(_ state: NativeLocalLiveReport.ProviderState) -> String {
        switch state {
        case .unknown: tr("Inconnu", "Unknown")
        case .present: tr("Processus détecté · activité inconnue", "Process detected · activity unknown")
        case .absent: tr("Processus non détecté", "Process not detected")
        case .limited: tr("Signalé limité", "Reported limited")
        case .available: tr("Signalé disponible", "Reported available")
        case .busy: tr("Signalé occupé", "Reported busy")
        }
    }
}
