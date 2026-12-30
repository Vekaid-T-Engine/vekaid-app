#if canImport(CryptoKit)
import SwiftUI
import Foundation
import CryptoKit

struct NativeEvidenceReview: Codable {
    let fingerprint: String
    let status: String
    let note: String
    let date: Date
}

enum NativeEvidenceReviews {
    static let key = "vekaid.native.evidenceReview.v1"
    static func fingerprint(_ item: NativeSkillEvidence) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let bytes = try? encoder.encode(item) else { return nil }
        return SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
    }
    static func read(_ data: Data) -> [String: NativeEvidenceReview]? {
        if data.isEmpty { return [:] }
        guard data.count <= 1_000_000, let decoded = try? JSONDecoder().decode([String: NativeEvidenceReview].self, from: data),
              decoded.count <= NativeEvidenceRegister.maxEntries else { return nil }
        return decoded
    }
    static func review(_ item: NativeSkillEvidence, _ data: Data) -> NativeEvidenceReview? {
        guard let record = read(data)?[item.id], record.fingerprint == fingerprint(item) else { return nil }
        return record
    }
    static func label(_ status: String?, _ french: Bool) -> String {
        switch status {
        case "self": return french ? "Auto-évaluation déclarée (non validée)" : "Self-assessment declared (not validated)"
        case "external": return french ? "Retour externe déclaré (non authentifié)" : "External feedback declared (not authenticated)"
        case "revise": return french ? "À retravailler (déclaré)" : "Needs revision (declared)"
        default: return french ? "Résultat déclaré · non revu" : "Reported outcome · not reviewed"
        }
    }
}

struct NativeEvidenceReviewBadge: View {
    let evidence: NativeSkillEvidence
    let language: NativeShellLocale
    @AppStorage(NativeAccounts.storageKey(NativeEvidenceReviews.key)) private var data = Data()
    var body: some View {
        Label(NativeEvidenceReviews.label(NativeEvidenceReviews.review(evidence, data)?.status, language.identifier == "fr"), systemImage: "doc.text.magnifyingglass")
            .font(.caption).foregroundStyle(.secondary)
    }
}

struct NativeEvidenceReviewView: View {
    let evidence: NativeSkillEvidence
    let language: NativeShellLocale
    var suggestedText: String? = nil
    @AppStorage(NativeAccounts.storageKey(NativeEvidenceReviews.key)) private var data = Data()
    @State private var status = "self"
    @State private var note = ""
    @State private var message = ""
    @State private var clear = false
    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ a: String, _ b: String) -> String { fr ? a : b }
    var body: some View {
        VEKAIDSignatureForm {
            Section {
                Text(evidence.proof).textSelection(.enabled)
                Text(tr("Ce statut documente ton examen personnel de la preuve. Un retour externe reste déclaré par toi, et n’est pas authentifié par VEKAID. Aucun score Academy ou diplôme n’est modifié.", "This status records your own review of the evidence. External feedback is reported by you, not authenticated by VEKAID. No Academy score or qualification is changed.")).font(.footnote).foregroundStyle(.secondary)
                Picker(tr("Statut déclaré de l’examen", "Declared review status"), selection: $status) {
                    ForEach(["self", "external", "revise"], id: \.self) { value in
                        Text(NativeEvidenceReviews.label(value, fr)).tag(value)
                    }
                }
                Text(tr("Qu’as-tu vérifié ? Quel résultat réel as-tu constaté ?", "What did you check? What did you actually observe?")).font(.headline)
                TextEditor(text: $note).frame(minHeight: 110)
                if let suggestedText, !suggestedText.isEmpty {
                    Button(tr("Insérer un extrait (à relire)", "Insert an excerpt (review it)")) {
                        let separator = note.isEmpty ? "" : "\n\n"
                        let room = max(0, 1000 - note.utf16.count - separator.utf16.count)
                        var excerpt = ""
                        for character in suggestedText {
                            guard excerpt.utf16.count + String(character).utf16.count <= room else { break }
                            excerpt.append(character)
                        }
                        if !excerpt.isEmpty { note += separator + excerpt }
                    }.disabled(note.utf16.count >= 998)
                    Text(tr("Le texte extrait peut contenir des erreurs. Aucun résultat ne sera enregistré sans ta validation.", "Extracted text may contain errors. Nothing is saved until you validate it.")).font(.caption).foregroundStyle(.secondary)
                }
                Button(tr("Enregistrer l’examen", "Save review")) { save() }
                    .disabled(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || note.utf16.count > 1000 || NativeEvidenceReviews.read(data) == nil)
                if NativeEvidenceReviews.review(evidence, data) != nil {
                    Button(tr("Effacer l’examen", "Clear review"), role: .destructive) { clear = true }
                }
                if !message.isEmpty { Text(message).font(.footnote) }
            }
        }
        .navigationTitle(tr("Examen de la preuve", "Evidence review"))
        .onAppear {
            if let existing = NativeEvidenceReviews.review(evidence, data) { status = existing.status; note = existing.note }
        }
        .confirmationDialog(tr("Effacer uniquement cet examen ?", "Clear only this review?"), isPresented: $clear) {
            Button(tr("Effacer", "Clear"), role: .destructive) {
                if var records = NativeEvidenceReviews.read(data) {
                    records.removeValue(forKey: evidence.id)
                    if persist(records) { note = ""; status = "self"; message = tr("Examen effacé.", "Review cleared.") }
                }
            }
            Button(tr("Annuler", "Cancel"), role: .cancel) {}
        }
    }
    private func save() {
        guard let fresh = try? NativeEvidenceStore.appStore().load().first(where: { $0.id == evidence.id }),
              fresh == evidence, let fingerprint = NativeEvidenceReviews.fingerprint(evidence),
              var records = NativeEvidenceReviews.read(data), note.utf16.count <= 1000,
              !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            message = tr("Preuve modifiée ou stockage indisponible.", "Evidence changed or storage unavailable."); return
        }
        records[evidence.id] = .init(fingerprint: fingerprint, status: status, note: note.trimmingCharacters(in: .whitespacesAndNewlines), date: Date())
        if persist(records) { message = tr("Examen enregistré.", "Review saved.") }
    }
    private func persist(_ records: [String: NativeEvidenceReview]) -> Bool {
        guard records.count <= NativeEvidenceRegister.maxEntries,
              let bytes = try? JSONEncoder().encode(records), bytes.count <= 1_000_000 else {
            message = tr("Limite de stockage atteinte.", "Storage limit reached."); return false
        }
        data = bytes
        return true
    }
}
#endif
