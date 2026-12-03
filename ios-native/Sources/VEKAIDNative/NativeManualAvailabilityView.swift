import SwiftUI
import UniformTypeIdentifiers

struct NativeManualAvailabilityView: View {
    let language: NativeShellLocale
    @State private var report: NativeManualAvailability?
    @State private var picking = false
    @State private var reading = false
    @State private var invalid = false

    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }

    var body: some View {
        List {
            Section {
                Text(tr("Suivi manuel historique. Aucun quota réel consulté. Une heure de reprise ne confirme pas la disponibilité.",
                        "Historical manual reports. No live quotas checked. A reset estimate is not proof of availability."))
                    .foregroundStyle(.secondary)
                Button(tr("Importer le suivi Web", "Import Web availability report")) { picking = true }
                    .disabled(reading)
                    .accessibilityIdentifier("manual-availability-import")
                if reading { ProgressView() }
                if invalid {
                    Text(tr("Export invalide ou non plus récent. Le rapport affiché n’a pas changé.",
                            "Invalid or not newer. The displayed report has not changed."))
                }
                if let report {
                    LabeledContent(tr("Exporté le", "Exported on"), value: report.exportedAt.formatted())
                    Button(tr("Retirer de l’affichage", "Clear from view"), role: .destructive) {
                        self.report = nil
                        invalid = false
                    }.disabled(reading)
                } else {
                    Text(tr("Aucun rapport chargé.", "No report loaded.")).foregroundStyle(.secondary)
                }
            }
            Section(tr("Sept services", "Seven services")) {
                ForEach(NativeManualAvailability.Service.allCases, id: \.self) { service in
                    let row = report?.observations.first { $0.id == service }
                    VStack(alignment: .leading, spacing: 5) {
                        Text(verbatim: service.title).font(.headline)
                        Text(label(row?.state ?? .unknown))
                        if let at = row?.observedAt {
                            LabeledContent(tr("Observé le", "Observed on"), value: at.formatted())
                        }
                        if let reset = row?.resetLocal {
                            LabeledContent(tr("Reprise à confirmer (heure Web sans fuseau)", "Reset to confirm (Web local time, no zone)"),
                                           value: reset.replacingOccurrences(of: "T", with: " "))
                        }
                        if let note = row?.note, !note.isEmpty { Text(verbatim: note) }
                    }.padding(.vertical, 4)
                }
            }
        }
        .navigationTitle(tr("Disponibilité IA", "AI availability"))
        .fileImporter(isPresented: $picking, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            invalid = false
            let previous = report?.exportedAt
            Task { @MainActor in
                defer { reading = false }
                do {
                    report = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        let bytes = try NativeLocalLiveReportStore.readBounded(url, maxBytes: NativeManualAvailability.maxBytes)
                        return try NativeManualAvailability.decode(bytes, previous: previous)
                    }.value
                } catch { invalid = true }
            }
        }
    }

    private func label(_ status: NativeManualAvailability.Status) -> String {
        switch status {
        case .unknown: return tr("Non vérifié", "Unverified")
        case .available: return tr("Disponible au moment déclaré", "Available when reported")
        case .cooldown: return tr("Cooldown déclaré", "Cooldown reported")
        case .unavailable: return tr("Indisponibilité déclarée", "Unavailability reported")
        }
    }
}
