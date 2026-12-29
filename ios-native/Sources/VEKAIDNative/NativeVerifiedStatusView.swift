import SwiftUI
#if canImport(LocalAuthentication)
import LocalAuthentication
#endif
#if canImport(AVFoundation)
import AVFoundation
#endif

/// Local observations only. Availability is never presented as a successful end-to-end operation.
struct NativeVerifiedStatusView: View {
    let language: NativeShellLocale
    @State private var rows: [Observation] = []
    @State private var checking = false

    private struct Observation: Identifiable {
        let id: String
        let label: String
        let value: String
        let observedAt: Date?
        let available: Bool?
    }

    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private var report: String {
        let format = ISO8601DateFormatter()
        return (["VEKAID · " + tr("État observé", "Observed status")] + rows.map {
            $0.label + ": " + $0.value + " · " + ($0.observedAt.map { format.string(from: $0) } ?? tr("inconnu", "unknown"))
        }).joined(separator: "\n")
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr("Contrôles locaux, sans connexion ni authentification. Une disponibilité ne prouve pas qu’un service fonctionne de bout en bout.", "Local checks without a connection or authentication attempt. Availability does not prove a service works end to end."))
                    .font(.footnote).foregroundStyle(.secondary)
                Button { Task { await observe() } } label: {
                    Label(tr("Vérifier maintenant", "Check now"), systemImage: "arrow.clockwise")
                }.disabled(checking)
                if checking { ProgressView() }
                if !rows.isEmpty { ShareLink(item: report) }
            }
            ForEach(rows) { item in
                Section {
                    Label(item.label, systemImage: item.available == true ? "checkmark.circle" : (item.available == false ? "exclamationmark.triangle" : "questionmark.circle"))
                        .font(.headline)
                    Text(verbatim: item.value)
                    if let when = item.observedAt {
                        Text(when.formatted(.dateTime.year().month().day().hour().minute().locale(language.locale)))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(tr("État vérifié", "Verified status"))
        .task { if rows.isEmpty { await observe() } }
    }

    @MainActor private func observe() async {
        guard !checking else { return }
        checking = true
        defer { checking = false }
        let now = Date()
        var result: [Observation] = []
        func add(_ id: String, _ label: String, _ value: String, _ date: Date?, _ available: Bool?) {
            result.append(.init(id: id, label: label, value: value, observedAt: date, available: available))
        }
        let unknown = tr("Non vérifié", "Not verified")
        if let edition = await NativeBriefingRepository().offline(now: now) {
            let recent = edition.edition.isCurrent(now: now)
            add("briefing", tr("Veille locale", "Local briefing"), "\(edition.edition.items.count) · " + (recent ? tr("Édition récente", "Recent edition") : tr("Édition ancienne", "Older edition")), edition.edition.generatedAt, recent)
        } else { add("briefing", tr("Veille locale", "Local briefing"), unknown, nil, nil) }
        do {
            let index = try AcademyCatalog.index()
            let locale = AcademyCatalog.preferredLocale(language.identifier, supported: index.locales)
            let pack = try AcademyCatalog.language(locale, index: index)
            add("academy", "Academy", "\(pack.lessons.count) · " + tr("Catalogue lisible localement", "Local catalogue readable"), now, true)
        } catch { add("academy", "Academy", tr("Catalogue indisponible", "Catalogue unavailable"), now, false) }
        do {
            _ = try NativeWorkspaceStore.defaultStore().load()
            _ = try NativeEvidenceStore.appStore().load()
            add("storage", tr("Stockage", "Storage"), tr("Registres lisibles", "Registers readable"), now, true)
        } catch { add("storage", tr("Stockage", "Storage"), tr("Lecture impossible", "Read failed"), now, false) }
        #if canImport(LocalAuthentication)
        var authError: NSError?
        let available = LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: &authError)
        add("lock", tr("Verrouillage", "Device lock"), available ? tr("Authentification système disponible", "System authentication available") : tr("Authentification indisponible", "Authentication unavailable"), now, available)
        #endif
        #if os(iOS) && canImport(AVFoundation)
        let voices = NativeBriefingSpeechPlayer().voices(for: language.identifier)
        add("speech", tr("Voix installées", "Installed voices"), "\(voices.count) · HD \(voices.filter { $0.quality.rawValue > 1 }.count)", now, voices.isEmpty ? false : true)
        #endif
        // No account credentials or person-related values enter this report.
        add("account", tr("Compte et e-mail", "Account and email"), unknown, nil, nil)
        if let report = try? NativeLocalLiveReportStore.appStore().load(now: now), let at = report.observedAt {
            add("connect", "Connect", report.isStale(at: now) ? tr("Dernière observation expirée", "Last observation expired") : tr("Rapport récent disponible", "Recent report available"), at, report.isStale(at: now) ? nil : true)
        } else { add("connect", "Connect", unknown, nil, nil) }
        if let crash = NativeReleaseDiagnostics.shared.summary {
            add("crash", "MetricKit", "\(crash.crashReportCount) · " + tr("Dernier lot reçu, pas un taux de crash", "Last received batch, not a crash rate"), crash.receivedAt, nil)
        } else { add("crash", "MetricKit", unknown, nil, nil) }
        rows = result
    }
}
