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
    var project: String? = nil
    var stage: Int? = nil
    var isApp: Bool? = nil
}

struct NativeReleaseReviewDraft: Equatable {
    var version = ""
    var result = "pending"
    var notes = ""
    var project = ""
    var appProject = true
    var stage = 0

    var isStarted: Bool {
        !project.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || stage != 0 || !appProject ||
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
    init(language: NativeShellLocale, checked: Int, total: Int, draft: Binding<NativeReleaseReviewDraft>) {
        self.language = language
        self.checked = checked
        self.total = total
        self._version = draft.version
        self._result = draft.result
        self._notes = draft.notes
        self._project = draft.project
        self._appProject = draft.appProject
        self._stage = draft.stage
    }

    let language: NativeShellLocale
    let checked: Int
    let total: Int
    @AppStorage(NativeAccounts.storageKey("vekaid.native.releaseReview.v1")) private var data = Data()
    @Binding private var version: String
    @Binding private var project: String
    @Binding private var stage: Int
    @Binding private var appProject: Bool
    @State private var captureMessage = ""
    @State private var reviewOwner = NativeAccountLoadToken()
    private let reviewKey = NativeAccounts.storageKey("vekaid.native.releaseReview.v1")
    private func matchesReview(_ expected: Data) -> Bool {
        guard reviewOwner.matchesCurrent(), reviewKey == NativeAccounts.storageKey("vekaid.native.releaseReview.v1") else { return false }
        guard let raw = UserDefaults.standard.object(forKey: reviewKey) else { return expected.isEmpty }
        return (raw as? Data) == expected
    }
    private static let deliveryLabels: [String: [String]] = [
        "fr": ["Vue générale","Construire","Tester","Sécuriser","Déployer","Faire découvrir","Prouver","Prochaine étape","Étapes acceptées manuellement","Sans fiche"],
        "en": ["Overview","Build","Test","Secure","Deploy","Discover","Prove","Next step","Manually accepted stages","No record"],
        "de": ["Übersicht","Erstellen","Testen","Absichern","Bereitstellen","Bekannt machen","Nachweisen","Nächster Schritt","Manuell bestätigte Schritte","Kein Eintrag"],
        "es": ["Resumen","Crear","Probar","Proteger","Desplegar","Dar a conocer","Documentar","Siguiente paso","Etapas aceptadas manualmente","Sin registro"],
        "it": ["Panoramica","Creare","Testare","Proteggere","Distribuire","Promuovere","Documentare","Prossimo passo","Fasi accettate manualmente","Nessun dato"],
        "pt": ["Visão geral","Criar","Testar","Proteger","Implantar","Divulgar","Comprovar","Próxima etapa","Etapas aceitas manualmente","Sem registro"],
        "nl": ["Overzicht","Bouwen","Testen","Beveiligen","Uitrollen","Promoten","Aantonen","Volgende stap","Handmatig geaccepteerde stappen","Geen gegevens"],
        "ar": ["نظرة عامة","الإنشاء","الاختبار","الحماية","النشر","التعريف بالمشروع","التوثيق","الخطوة التالية","المراحل المقبولة يدويًا","لا يوجد سجل"],
        "hi": ["अवलोकन","बनाएँ","जाँचें","सुरक्षित करें","तैनात करें","प्रचार करें","प्रमाण दें","अगला चरण","मैन्युअल रूप से स्वीकृत चरण","कोई रिकॉर्ड नहीं"],
        "ru": ["Обзор","Сборка","Проверка","Защита","Развёртывание","Продвижение","Подтверждение","Следующий шаг","Этапы, принятые вручную","Нет записи"],
        "ja": ["概要","作成","テスト","保護","配信","紹介","証明","次のステップ","手動で承認したステップ","記録なし"],
        "ko": ["개요","빌드","테스트","보안","배포","홍보","증빙","다음 단계","수동으로 승인한 단계","기록 없음"],
        "tr": ["Genel bakış","Oluştur","Test et","Güvenliği sağla","Dağıt","Tanıt","Belgele","Sonraki adım","Elle onaylanan aşamalar","Kayıt yok"],
        "vi": ["Tổng quan","Xây dựng","Kiểm thử","Bảo mật","Triển khai","Giới thiệu","Minh chứng","Bước tiếp theo","Các bước được chấp nhận thủ công","Chưa có bản ghi"],
        "id": ["Ringkasan","Bangun","Uji","Amankan","Terapkan","Promosikan","Buktikan","Langkah berikutnya","Tahap yang diterima secara manual","Belum ada data"],
        "zh-Hans": ["概览","构建","测试","安全防护","部署","推广","提供证明","下一步","手动验收的阶段","暂无记录"],
    ]
    private var labels: [String] { Self.deliveryLabels[language.identifier] ?? Self.deliveryLabels["en"]! }
    private var stages: [String] { Array(labels.prefix(7)) }
    private var latestStages: [NativeReleaseReviewRecord] {
        let history = scopedRecords
        return (1...6).compactMap { number in history.first { $0.stage == number } }
    }
    private var stageSummary: some View {
        let latest = latestStages
        let accepted = latest.filter { $0.result == "accepted" }.compactMap(\.stage)
        let next = latest.first { $0.result == "anomaly" }?.stage ?? (1...6).first { !accepted.contains($0) }
        return VStack(alignment: .leading, spacing: 10) {
            ProgressView(value: Double(accepted.count), total: 6) {
                Text(labels[8])
            } currentValueLabel: {
                Text(NativeLocalizedCount.isolated(accepted.count, locale: language.locale) + " / " +
                     NativeLocalizedCount.isolated(6, locale: language.locale)).monospacedDigit()
            }
            if let next, next != stage {
                Button {
                    stage = next
                } label: {
                    Label(labels[7] + " · " + stageName(next), systemImage: "arrow.forward.circle")
                }.disabled(!notes.isEmpty || result != "pending")
            }
        }
    }
    private func stageName(_ value: Int?) -> String {
        guard let value, stages.indices.contains(value) else { return stages[0] }
        return stages[value]
    }
    private var guidance: String {
        switch stage {
        case 1: return tr("Identifie la version exacte, les prérequis et le fichier obtenu. Note où retrouver ce fichier.", "Identify the exact version, requirements and produced file. Record where to find it.")
        case 2: return tr("Choisis un parcours essentiel. Note les étapes, le résultat attendu, le résultat observé et le premier écart.", "Choose one essential flow. Record steps, expected result, observed result and first discrepancy.")
        case 3: return tr("Vérifie les permissions et la séparation des comptes avec des données fictives. Ne colle aucun secret.", "Check permissions and account separation using dummy data. Never paste secrets.")
        case 4: return appProject ? tr("Installe la version autorisée sur l’appareil cible. Note le numéro affiché et la procédure de retour.", "Install the approved version on the target device. Record the displayed build and rollback procedure.") :
            tr("Ouvre l’adresse publiée depuis un autre navigateur. Compare la version et note la procédure de retour.", "Open the published URL in another browser. Compare versions and record rollback steps.")
        case 5: return appProject ? tr("Demande à une personne de trouver la fonction principale à partir de la fiche de présentation. Note ce qui l’a guidée.", "Ask someone to find the core feature from the product listing. Record what helped.") :
            tr("Partage une page publique et observe son titre, sa description et son aperçu. Note l’URL et le résultat.", "Share a public page and inspect its title, description and preview. Record URL and result.")
        case 6: return tr("Rassemble la référence de version, une preuve consultable, les limites et la décision de livraison.", "Gather the version reference, accessible evidence, limitations and release decision.")
        default: return tr("Choisis une étape pour préparer une vérification. La fiche conserve tes observations pour ce projet et cette version.", "Choose a stage to prepare a check. The record keeps your observations for this project and version.")
        }
    }
    private var currentStageReport: String {
        let latest = latestStages
        let rows = (1...6).map { number -> String in
            guard let record = latest.first(where: { $0.stage == number }) else {
                return stageName(number) + " · " + labels[9]
            }
            return report(record)
        }
        let count = latest.filter { $0.result == "accepted" }.count
        let heading = tr("Dernier bilan déclaré par étape", "Latest self-reported outcome per stage")
        return ([heading + " · \(count)/6"] + rows).joined(separator: "\n\n")
    }

    private var scopedRecords: [NativeReleaseReviewRecord] {
        let name = project.trimmingCharacters(in: .whitespacesAndNewlines)
        let build = version.trimmingCharacters(in: .whitespacesAndNewlines)
        return (records ?? []).filter { $0.project == name && $0.version == build && ($0.isApp ?? true) == appProject }
    }
    private var guide: some View {
        Section(tr("Parcours de livraison", "Delivery plan")) {
            TextField(tr("Nom du projet", "Project name"), text: $project)
            Picker(tr("Support", "Platform"), selection: $appProject) {
                Text(tr("Application", "App")).tag(true)
                Text("Web").tag(false)
            }.pickerStyle(.segmented)
            Picker(tr("Étape", "Stage"), selection: $stage) {
                ForEach(stages.indices, id: \.self) { i in Text(stages[i]).tag(i) }
            }
            Text(guidance).font(.subheadline)
            if !scopedRecords.isEmpty {
                stageSummary
                if !latestStages.isEmpty {
                    ShareLink(item: currentStageReport) {
                        Label(tr("Partager le dernier bilan des six étapes", "Share latest six-stage summary"), systemImage: "list.bullet.clipboard")
                    }
                    Text(tr("Une seule révision par étape. Les anciennes anomalies restent dans le dossier complet.", "One review per stage. Earlier issues remain in the full dossier.")).font(.footnote)
                }
                ForEach(1..<7, id: \.self) { i in
                    let latest = scopedRecords.first { $0.stage == i }
                    LabeledContent(stageName(i), value: latest.map { resultLabel($0.result) } ?? labels[9])
                }
                ShareLink(item: scopedRecords.map(report).joined(separator: "\n\n——\n\n")) {
                    Label(tr("Partager le dossier de cette version", "Share this release dossier"), systemImage: "square.and.arrow.up")
                }
            }
        }
    }
    @Binding private var result: String
    @Binding private var notes: String
    @State private var status = ""
    @State private var deleting: UUID?
    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }
    private var records: [NativeReleaseReviewRecord]? {
        guard matchesReview(data) else { return nil }
        if data.isEmpty { return [] }
        guard let rows = try? JSONDecoder().decode([NativeReleaseReviewRecord].self, from: data),
              Set(rows.map(\.id)).count == rows.count else { return nil }
        return rows
    }
    private func resultLabel(_ value: String) -> String {
        NativeReleaseReviewReport.resultLabel(value, french: language.identifier == "fr")
    }
    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            guide
            Section {
                Text(tr("Documente une version et tes vérifications réelles. Cette fiche n’exécute ni compilation ni test.", "Record a version and your actual checks. This log does not compile or run tests."))
                    .font(.footnote).foregroundStyle(.secondary)
                TextField(tr("Version ou SHA", "Version or SHA"), text: $version)
                    .textInputAutocapitalization(.never)
                Picker(tr("État de la recette", "Acceptance status"), selection: $result) {
                    Text(resultLabel("pending")).tag("pending")
                    Text(resultLabel("anomaly")).tag("anomaly")
                    Text(resultLabel("accepted")).tag("accepted")
                }
                Text(tr("Résultats, anomalies ou preuve", "Results, issues or evidence")).font(.headline)
                Text(tr("Le rapport inclut la version, l’étape, la plateforme, la date et le bilan. Le nom du projet et les notes restent privés. Évite les données sensibles dans la version.", "The report includes the version, stage, platform, date and outcome. Project name and notes stay private. Keep sensitive data out of the version.")).font(.footnote)
                TextEditor(text: $notes).frame(minHeight: 110)
                LabeledContent(tr("Checklist actuelle (déclarative)", "Current checklist (self-reported)"), value: "\(checked)/\(total)")
                Button(tr("Enregistrer une révision", "Record revision")) { save() }
                    .disabled(project.count > 120 || (stage != 0 && project.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) || records == nil || version.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                              version.count > 120 || notes.count > 4000 ||
                              (result != "pending" && notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
                if !status.isEmpty { Text(status).font(.footnote) }
                if records == nil {
                    Text(tr("Historique illisible : aucune réécriture automatique.", "History unreadable: no automatic overwrite.")).foregroundStyle(.secondary)
                }
            }
            Section(tr("Historique des versions", "Release history")) {
                if !captureMessage.isEmpty { Text(captureMessage).font(.footnote) }
                if let records {
                    if records.isEmpty { Text(tr("Aucune révision enregistrée.", "No revisions recorded.")).foregroundStyle(.secondary) }
                    ForEach(records) { record in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(record.version).font(.headline)
                            if let name = record.project {
                                Button(name + " · " + stageName(record.stage)) {
                                    project = name; version = record.version; appProject = record.isApp ?? true
                                    stage = stages.indices.contains(record.stage ?? 0) ? (record.stage ?? 0) : 0
                                }.buttonStyle(.borderless).disabled(!notes.isEmpty || result != "pending")
                            }
                            Button(tr("Conserver dans Second Brain", "Save to Second Brain")) {
                                do {
                                    let outcome = try NativeWorkspaceCapture.capture(id: "release-" + record.id.uuidString, title: (record.project ?? "Release") + " · " + record.version, body: report(record))
                                    captureMessage = outcome == .saved ? tr("Fiche enregistrée.", "Record saved.") : tr("Déjà enregistrée.", "Already saved.")
                                } catch { captureMessage = tr("Copie impossible. Vérifie la corbeille et le stockage.", "Cannot save. Check trash and storage.") }
                            }.buttonStyle(.borderless)
                            Text(record.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(.secondary)
                            Text(resultLabel(record.result)).font(.subheadline.weight(.medium))
                            Text(tr("Checklist déclarative", "Self-reported checklist") + " · \(record.checked)/\(record.total)").font(.caption)
                            if !record.notes.isEmpty { Text(record.notes).textSelection(.enabled) }
                            HStack {
                                ShareLink(item: report(record)) { Label(tr("Partager le rapport", "Share report"), systemImage: "square.and.arrow.up") }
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
        let baseline = data
        guard var current = records, current.count < 100 else {
            status = tr("Historique plein ou illisible. Supprime une ancienne révision si nécessaire.", "History full or unreadable. Delete an old revision if needed."); return
        }
        let v = version.trimmingCharacters(in: .whitespacesAndNewlines)
        let n = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty, v.count <= 120, n.count <= 4000, result == "pending" || !n.isEmpty else { return }
        let name = project.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.count <= 120, stage == 0 || !name.isEmpty else { return }
        current.insert(.init(id: UUID(), version: v, date: Date(), result: result, notes: n, checked: checked, total: total, project: name.isEmpty ? nil : name, stage: stage, isApp: appProject), at: 0)
        if persist(current, expected: baseline) { if name.isEmpty { version = "" }; notes = ""; result = "pending"; status = tr("Révision enregistrée.", "Revision saved.") }
    }
    private func remove(_ id: UUID) {
        let baseline = data
        guard let current = records else { return }
        _ = persist(current.filter { $0.id != id }, expected: baseline)
    }
    private func persist(_ records: [NativeReleaseReviewRecord], expected: Data) -> Bool {
        guard matchesReview(expected), let encoded = try? JSONEncoder().encode(records), encoded.count <= 2_000_000 else {
            status = tr("Enregistrement impossible.", "Unable to save."); return false
        }
        data = encoded
        guard matchesReview(encoded) else {
            status = tr("Écriture non confirmée. Rouvre le journal avant de réessayer.", "Write not confirmed. Reopen the log before retrying.")
            return false
        }
        return true
    }
    private func report(_ record: NativeReleaseReviewRecord) -> String {
        let platform = record.isApp.map { $0 ? "App" : "Web" } ?? ""
        return [platform, stageName(record.stage),
                NativeReleaseReviewReport.text(record, french: language.identifier == "fr")]
            .filter { !$0.isEmpty }.joined(separator: "\n\n")
    }
}
