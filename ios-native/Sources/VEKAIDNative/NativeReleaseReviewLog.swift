import SwiftUI
import Foundation

/// Account-local manual acceptance records. Never promote a checklist to a tested build.
struct NativeReleaseReviewRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let version: String
    let date: Date
    let result: String
    let notes: String
    let checked: Int
    let total: Int
}

/// Unsaved acceptance form kept by the parent screen across back-and-forth
/// navigation between the checklist and its version history.
struct NativeReleaseReviewDraft: Equatable {
    var version = ""
    var result = "pending"
    var notes = ""

    var isStarted: Bool {
        !version.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || result != "pending"
    }

    mutating func reset() { self = NativeReleaseReviewDraft() }
}

/// Exported reports never include free-form notes, which may contain private data.
enum NativeReleaseReviewReport {
    static func resultLabel(_ value: String, french: Bool) -> String {
        switch value {
        case "accepted": return french ? "Acceptée par moi" : "Accepted by me"
        case "anomaly": return french ? "Anomalie constatée" : "Issue observed"
        default: return french ? "À vérifier" : "Needs verification"
        }
    }

    static func text(_ record: NativeReleaseReviewRecord, french: Bool) -> String {
        [
            french ? "VEKAID · Recette de version (rapport local)" : "VEKAID · Release acceptance (local report)",
            (french ? "Version : " : "Version: ") + record.version,
            record.date.formatted(),
            resultLabel(record.result, french: french),
            (french ? "Checklist déclarative" : "Self-reported checklist") + " \(record.checked)/\(record.total)",
            french ? "Notes détaillées exclues du rapport partagé (conservées uniquement sur cet appareil)."
                : "Detailed notes excluded from the shared report (kept on this device only).",
            french ? "Rapport saisi manuellement, pas une preuve de compilation automatique."
                : "Manually entered report; not proof of automated compilation."
        ].joined(separator: "\n\n")
    }
}

struct NativeReleaseReviewLog: View {
    let language: NativeShellLocale
    let checked: Int
    let total: Int
    @Binding var draft: NativeReleaseReviewDraft
    @AppStorage(NativeAccounts.storageKey("vekaid.native.releaseReview.v1")) private var data = Data()
    @State private var status = ""
    @State private var deleting: UUID?

    init(language: NativeShellLocale, checked: Int, total: Int, draft: Binding<NativeReleaseReviewDraft>) {
        self.language = language
        self.checked = checked
        self.total = total
        self._draft = draft
    }

    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private var records: [NativeReleaseReviewRecord]? {
        if data.isEmpty { return [] }
        return try? JSONDecoder().decode([NativeReleaseReviewRecord].self, from: data)
    }
    private func resultLabel(_ value: String) -> String {
        NativeReleaseReviewReport.resultLabel(value, french: fr)
    }
    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(tr("Documente une version et tes vérifications réelles. Cette fiche n’exécute ni compilation ni test.", "Record a version and your actual checks. This log does not compile or run tests."))
                    .font(.footnote).foregroundStyle(.secondary)
                TextField(tr("Version ou SHA", "Version or SHA"), text: $draft.version)
                    .textInputAutocapitalization(.never)
                Picker(tr("État de la recette", "Acceptance status"), selection: $draft.result) {
                    Text(resultLabel("pending")).tag("pending")
                    Text(resultLabel("anomaly")).tag("anomaly")
                    Text(resultLabel("accepted")).tag("accepted")
                }
                Text(tr("Résultats, anomalies ou preuve", "Results, issues or evidence")).font(.headline)
                TextEditor(text: $draft.notes).frame(minHeight: 110)
                LabeledContent(tr("Checklist actuelle (déclarative)", "Current checklist (self-reported)"), value: "\(checked)/\(total)")
                Text(tr("Les notes restent sur cet appareil et ne sont jamais incluses dans le rapport partagé.", "Notes stay on this device and are never included in the shared report."))
                    .font(.footnote).foregroundStyle(.secondary)
                Button(tr("Enregistrer une révision", "Record revision")) { save() }
                    .disabled(records == nil || draft.version.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              draft.version.count > 120 || draft.notes.count > 4000 ||
                              (draft.result != "pending" && draft.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
                if !status.isEmpty { Text(status).font(.footnote) }
                if records == nil {
                    Text(tr("Historique illisible : aucune réécriture automatique.", "History unreadable: no automatic overwrite.")).foregroundStyle(.secondary)
                }
            }
            Section(tr("Historique des versions", "Release history")) {
                if let records {
                    if records.isEmpty { Text(tr("Aucune révision enregistrée.", "No revisions recorded.")).foregroundStyle(.secondary) }
                    ForEach(records) { record in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(record.version).font(.headline)
                            Text(record.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(.secondary)
                            Text(resultLabel(record.result)).font(.subheadline.weight(.medium))
                            Text(tr("Checklist déclarative", "Self-reported checklist") + " · \(record.checked)/\(record.total)").font(.caption)
                            if !record.notes.isEmpty { Text(record.notes).textSelection(.enabled) }
                            HStack {
                                ShareLink(item: NativeReleaseReviewReport.text(record, french: fr)) { Label(tr("Partager le rapport", "Share report"), systemImage: "square.and.arrow.up") }
                                Spacer()
                                Button(role: .destructive) { deleting = record.id } label: { Image(systemName: "trash") }
                                    .accessibilityLabel(tr("Supprimer cette révision", "Delete this revision"))
                            }.buttonStyle(.borderless)
                        }.padding(.vertical, 6)
                    }
                }
            }
        }
        .navigationTitle(tr("Recette et versions", "Acceptance and versions"))
        .confirmationDialog(tr("Supprimer cette révision ?", "Delete this revision?"), isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button(tr("Supprimer", "Delete"), role: .destructive) { if let id = deleting { remove(id) }; deleting = nil }
            Button(tr("Annuler", "Cancel"), role: .cancel) { deleting = nil }
        }
    }
    private func save() {
        guard var current = records, current.count < 100 else {
            status = tr("Historique plein ou illisible. Supprime une ancienne révision si nécessaire.", "History full or unreadable. Delete an old revision if needed."); return
        }
        let v = draft.version.trimmingCharacters(in: .whitespacesAndNewlines)
        let n = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty, v.count <= 120, n.count <= 4000, draft.result == "pending" || !n.isEmpty else { return }
        current.insert(.init(id: UUID(), version: v, date: Date(), result: draft.result, notes: n, checked: checked, total: total), at: 0)
        if persist(current) {
            draft.reset()
            status = tr("Révision enregistrée.", "Revision saved.")
        }
    }
    private func remove(_ id: UUID) {
        guard let current = records else { return }
        _ = persist(current.filter { $0.id != id })
    }
    private func persist(_ records: [NativeReleaseReviewRecord]) -> Bool {
        guard let encoded = try? JSONEncoder().encode(records), encoded.count <= 2_000_000 else {
            status = tr("Enregistrement impossible.", "Unable to save."); return false
        }
        data = encoded
        return true
    }
}
