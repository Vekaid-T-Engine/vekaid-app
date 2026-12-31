import SwiftUI
#if canImport(LocalAuthentication)
import LocalAuthentication
#endif
#if canImport(AVFoundation)
import AVFoundation
#endif

/// Explicit states for device-local observations: never conflate a missing
/// value, an expired/older observation and a fresh verified check.
enum NativeObservationStatus: String, Codable, Equatable {
    case verified, stale, unknown, unavailable

    func label(french: Bool) -> String {
        switch self {
        case .verified: return french ? "Vérifié" : "Verified"
        case .stale: return french ? "Ancien" : "Stale"
        case .unknown: return french ? "Inconnu" : "Unknown"
        case .unavailable: return french ? "Indisponible" : "Unavailable"
        }
    }

    var systemImage: String {
        switch self {
        case .verified: return "checkmark.circle"
        case .stale: return "clock.arrow.circlepath"
        case .unknown: return "questionmark.circle"
        case .unavailable: return "exclamationmark.triangle"
        }
    }
}

enum NativeVerificationFreshness {
    static let limit: TimeInterval = 3600
    static func isOld(_ date: Date, now: Date) -> Bool { now.timeIntervalSince(date) > limit }
}

/// Codable observation; legacy history stored `available: Bool?` and is mapped
/// to the explicit status on decode without discarding existing data.
struct NativeStatusObservation: Codable, Identifiable, Equatable {
    let id: String
    let label: String
    let value: String
    let observedAt: Date?
    let status: NativeObservationStatus

    init(id: String, label: String, value: String, observedAt: Date?, status: NativeObservationStatus) {
        self.id = id
        self.label = label
        self.value = value
        self.observedAt = observedAt
        self.status = status
    }

    private enum CodingKeys: String, CodingKey {
        case id, label, value, observedAt, status, available
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        label = try container.decode(String.self, forKey: .label)
        value = try container.decode(String.self, forKey: .value)
        observedAt = try container.decodeIfPresent(Date.self, forKey: .observedAt)
        if let stored = try container.decodeIfPresent(NativeObservationStatus.self, forKey: .status) {
            status = stored
        } else if let available = try container.decodeIfPresent(Bool.self, forKey: .available) {
            status = available ? .verified : .unavailable
        } else {
            status = .unknown
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(label, forKey: .label)
        try container.encode(value, forKey: .value)
        try container.encodeIfPresent(observedAt, forKey: .observedAt)
        try container.encode(status, forKey: .status)
    }
}

/// Exported reports contain only fixed observation labels, values and dates,
/// never account identifiers or free-form private data.
enum NativeVerificationReport {
    static func text(rows: [NativeStatusObservation], checkedAt: Date?, french: Bool) -> String {
        let format = ISO8601DateFormatter()
        var lines = [french ? "VEKAID · État observé (rapport local)" : "VEKAID · Observed status (local report)"]
        if let checkedAt {
            lines.append((french ? "Contrôle : " : "Check: ") + format.string(from: checkedAt))
        }
        for row in rows {
            let when = row.observedAt.map { format.string(from: $0) } ?? (french ? "inconnu" : "unknown")
            lines.append(row.label + " [" + row.status.label(french: french) + "]: " + row.value + " · " + when)
        }
        lines.append(french
                     ? "Rapport local sans identifiant de compte ni donnée personnelle. Une disponibilité ne prouve pas un service de bout en bout."
                     : "Local report without any account identifier or personal data. Availability does not prove end-to-end service.")
        return lines.joined(separator: "\n")
    }
}

/// Local observations only. Availability is never presented as a successful end-to-end operation.
struct NativeVerifiedStatusView: View {
    let language: NativeShellLocale
    @State private var rows: [NativeStatusObservation] = []
    @State private var checking = false
    @State private var checkedAt: Date?
    // Device-local observations only; never records account identifiers or credentials.
    @AppStorage("vekaid.native.deviceObservations.v1") private var historyData = Data()
    @State private var historyWriteFailed = false
    @State private var confirmClearHistory = false

    private struct Snapshot: Codable, Identifiable {
        let id: UUID
        let at: Date
        let rows: [NativeStatusObservation]
    }

    private var history: [Snapshot] {
        guard historyData.count <= 64 * 1024 else { return [] }
        return (try? JSONDecoder().decode([Snapshot].self, from: historyData)) ?? []
    }

    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private var report: String {
        NativeVerificationReport.text(rows: rows, checkedAt: checkedAt, french: fr)
    }
    private var statusSummary: String {
        let verified = rows.filter { $0.status == .verified }.count
        let stale = rows.filter { $0.status == .stale }.count
        let unknown = rows.filter { $0.status == .unknown }.count
        let unavailable = rows.filter { $0.status == .unavailable }.count
        return tr("\(verified) vérifiés · \(stale) anciens · \(unknown) inconnus · \(unavailable) indisponibles",
                  "\(verified) verified · \(stale) stale · \(unknown) unknown · \(unavailable) unavailable")
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr("Contrôles locaux, sans connexion ni authentification. Une disponibilité ne prouve pas qu’un service fonctionne de bout en bout.", "Local checks without a connection or authentication attempt. Availability does not prove a service works end to end."))
                    .font(.footnote).foregroundStyle(.secondary)
                if let checkedAt {
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        VStack(alignment: .leading, spacing: 4) {
                            Label(NativeVerificationFreshness.isOld(checkedAt, now: context.date) ? tr("Observation à renouveler", "Observation needs refreshing") : tr("Observation récente", "Recent observation"),
                                  systemImage: "clock")
                                .font(.footnote)
                            Text(checkedAt.formatted(.dateTime.year().month().day().hour().minute().locale(language.locale)))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                if !rows.isEmpty {
                    Text(statusSummary).font(.footnote).foregroundStyle(.secondary)
                }
                Button { Task { await observe(recordHistory: true) } } label: {
                    Label(tr("Vérifier maintenant", "Check now"), systemImage: "arrow.clockwise")
                }.disabled(checking)
                if checking { ProgressView() }
                if !rows.isEmpty {
                    ShareLink(item: report) { Label(tr("Partager le rapport local", "Share local report"), systemImage: "square.and.arrow.up") }
                    Text(tr("Le rapport partagé contient uniquement ces observations locales, sans identifiant de compte ni donnée personnelle.", "The shared report contains only these local observations, without account identifiers or personal data."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            ForEach(rows) { item in
                Section {
                    Label(item.label, systemImage: item.status.systemImage)
                        .font(.headline)
                    Text(item.status.label(french: fr)).font(.caption).foregroundStyle(.secondary)
                    Text(verbatim: item.value)
                    if let when = item.observedAt {
                        Text(when.formatted(.dateTime.year().month().day().hour().minute().locale(language.locale)))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Section {
                if historyWriteFailed || (!historyData.isEmpty && history.isEmpty) {
                    Text(tr("Historique illisible ou non enregistré. Les données existantes ne sont pas remplacées.", "History could not be read or saved. Existing data is not overwritten."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if history.isEmpty {
                    Text(tr("Les vérifications manuelles sont conservées ici, sur cet appareil.", "Manual checks are kept here, on this device."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                ForEach(history) { snapshot in
                    DisclosureGroup(snapshot.at.formatted(.dateTime.year().month().day().hour().minute().locale(language.locale))) {
                        ForEach(snapshot.rows) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: item.label).font(.subheadline.weight(.semibold))
                                Text(verbatim: item.status.label(french: fr) + " · " + item.value).font(.footnote)
                                if let when = item.observedAt {
                                    Text(when.formatted(.dateTime.year().month().day().hour().minute().locale(language.locale)))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                if !historyData.isEmpty {
                    Button(tr("Effacer l’historique des observations", "Clear observation history"), role: .destructive) { confirmClearHistory = true }
                        .confirmationDialog(tr("Effacer uniquement cet historique local ?", "Clear only this local history?"), isPresented: $confirmClearHistory) {
                            Button(tr("Effacer", "Clear"), role: .destructive) { historyData = Data(); historyWriteFailed = false }
                        }
                }
            } header: {
                Text(tr("Historique des vérifications", "Check history"))
            }
        }
        .navigationTitle(tr("État vérifié", "Verified status"))
        .task { if rows.isEmpty { await observe(recordHistory: false) } }
    }

    @MainActor private func observe(recordHistory: Bool) async {
        guard !checking else { return }
        checking = true
        defer { checking = false }
        let now = Date()
        var result: [NativeStatusObservation] = []
        func add(_ id: String, _ label: String, _ value: String, _ date: Date?, _ status: NativeObservationStatus) {
            result.append(.init(id: id, label: label, value: value, observedAt: date, status: status))
        }
        let unknown = tr("Non vérifié", "Not verified")
        if let edition = await NativeBriefingRepository().offline(now: now) {
            let recent = edition.edition.isCurrent(now: now)
            add("briefing", tr("Veille locale", "Local briefing"), "\(edition.edition.items.count) · " + (recent ? tr("Édition récente", "Recent edition") : tr("Édition ancienne", "Older edition")), edition.edition.generatedAt, recent ? .verified : .stale)
        } else { add("briefing", tr("Veille locale", "Local briefing"), unknown, nil, .unknown) }
        do {
            let index = try AcademyCatalog.index()
            let locale = AcademyCatalog.preferredLocale(language.identifier, supported: index.locales)
            let pack = try AcademyCatalog.language(locale, index: index)
            add("academy", "Academy", "\(pack.lessons.count) · " + tr("Catalogue lisible localement", "Local catalogue readable"), now, .verified)
        } catch { add("academy", "Academy", tr("Catalogue indisponible", "Catalogue unavailable"), now, .unavailable) }
        do {
            _ = try NativeWorkspaceStore.defaultStore().load()
            _ = try NativeEvidenceStore.appStore().load()
            add("storage", tr("Stockage", "Storage"), tr("Registres lisibles", "Registers readable"), now, .verified)
        } catch { add("storage", tr("Stockage", "Storage"), tr("Lecture impossible", "Read failed"), now, .unavailable) }
        #if canImport(LocalAuthentication)
        var authError: NSError?
        let available = LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: &authError)
        add("lock", tr("Verrouillage", "Device lock"), available ? tr("Authentification système disponible", "System authentication available") : tr("Authentification indisponible", "Authentication unavailable"), now, available ? .verified : .unavailable)
        #endif
        #if os(iOS) && canImport(AVFoundation)
        let voices = NativeBriefingSpeechPlayer().voices(for: language.identifier)
        add("speech", tr("Voix installées", "Installed voices"), "\(voices.count) · HD \(voices.filter { $0.quality.rawValue > 1 }.count)", now, voices.isEmpty ? .unavailable : .verified)
        #endif
        // No account credentials or person-related values enter this report.
        add("account", tr("Compte et e-mail", "Account and email"), unknown, nil, .unknown)
        if let report = try? NativeLocalLiveReportStore.appStore().load(now: now), let at = report.observedAt {
            let stale = report.isStale(at: now)
            add("connect", "Connect", stale ? tr("Dernière observation expirée", "Last observation expired") : tr("Rapport récent disponible", "Recent report available"), at, stale ? .stale : .verified)
        } else { add("connect", "Connect", unknown, nil, .unknown) }
        if let crash = NativeReleaseDiagnostics.shared.summary {
            add("crash", "MetricKit", "\(crash.crashReportCount) · " + tr("Dernier lot reçu, pas un taux de crash", "Last received batch, not a crash rate"), crash.receivedAt, .unknown)
        } else { add("crash", "MetricKit", unknown, nil, .unknown) }
        guard !Task.isCancelled else { return }
        rows = result
        checkedAt = now
        if recordHistory {
            // Corrupt data is left untouched until the user explicitly clears it.
            if !historyData.isEmpty && history.isEmpty { historyWriteFailed = true; return }
            let updated = Array(([Snapshot(id: UUID(), at: now, rows: result)] + history).prefix(12))
            guard let data = try? JSONEncoder().encode(updated), data.count <= 64 * 1024 else { historyWriteFailed = true; return }
            historyData = data
            historyWriteFailed = false
        }
    }
}
