import Foundation
import SwiftUI

/// Voluntary device-level counts only. No account IDs, event timestamps, content or network transport.
enum NativeProductEvent: String, CaseIterable {
    case missionCreated = "mission_created"
    case academySessionStarted = "academy_session_first_answer_saved"
    case academySessionCompleted = "academy_session_all_answers_saved"
    case academySummaryViewed = "academy_session_summary_reached"
    case briefingRefreshRequested = "briefing_manual_refresh_requested"
}

/// The UI calls this on its main execution path, after confirmed actions. Defaults can be injected in tests.
struct NativeProductMetrics {
    static let enabledKey = "vekaid.native.productMetrics.enabled.v1"
    static let countsKey = "vekaid.native.productMetrics.counts.v1"
    static let maximum = 1_000_000
    var defaults: UserDefaults = .standard

    var enabled: Bool { defaults.bool(forKey: Self.enabledKey) }

    func setEnabled(_ value: Bool) {
        defaults.set(value, forKey: Self.enabledKey)
        if !value { clear() }
    }

    func clear() { defaults.removeObject(forKey: Self.countsKey) }

    var counts: [NativeProductEvent: Int] {
        guard enabled else { return [:] }
        let stored = defaults.dictionary(forKey: Self.countsKey) ?? [:]
        return Dictionary(uniqueKeysWithValues: NativeProductEvent.allCases.map { event in
            let count = stored[event.rawValue] as? Int ?? 0
            return (event, min(Self.maximum, max(0, count)))
        })
    }

    func record(_ event: NativeProductEvent) {
        guard enabled else { return }
        var next = counts
        next[event] = min(Self.maximum, (next[event] ?? 0) + 1)
        defaults.set(Dictionary(uniqueKeysWithValues: next.map { ($0.key.rawValue, $0.value) }), forKey: Self.countsKey)
    }

    var report: String? {
        guard enabled else { return nil }
        let snapshot = counts
        guard snapshot.values.contains(where: { $0 > 0 }) else { return nil }
        return (["VEKAID local product metrics v1", "event,count"] + NativeProductEvent.allCases.map {
            "\($0.rawValue),\(snapshot[$0] ?? 0)"
        }).joined(separator: "\n")
    }
}

enum NativeProductMetricsCopy {
    enum Key: Int, CaseIterable {
        case title, detail, enable, off, countDescription, clear, share, cancel, confirm
        case mission, start, finish, summary, refresh
    }
    static func text(_ key: Key, _ locale: String) -> String {
        (locale == "fr" ? fr : en)[key.rawValue]
    }
    static func label(_ event: NativeProductEvent, _ locale: String) -> String {
        switch event {
        case .missionCreated: return text(.mission, locale)
        case .academySessionStarted: return text(.start, locale)
        case .academySessionCompleted: return text(.finish, locale)
        case .academySummaryViewed: return text(.summary, locale)
        case .briefingRefreshRequested: return text(.refresh, locale)
        }
    }
    private static let fr = [
        "Mesures d’utilisation locales", "Facultatif : conserver uniquement des compteurs d’actions sur cet appareil, sans identifiant, contenu, historique de navigation ni envoi automatique. Ils ne distinguent pas les comptes de cet appareil.", "Autoriser les compteurs locaux", "Aucun compteur enregistré. La progression Academy et les missions ne sont pas affectées.", "Actions depuis l’activation ou la dernière remise à zéro. Ce ne sont ni des utilisateurs uniques ni des taux de conversion. Les compteurs sont plafonnés à un million.", "Effacer les compteurs", "Partager les compteurs", "Annuler", "Effacer ces mesures locales ?",
        "Missions créées", "Sessions Academy avec une première réponse enregistrée", "Sessions Academy entièrement répondues", "Bilans Academy atteints", "Demandes manuelles d’actualisation de la veille"
    ]
    private static let en = [
        "Local usage metrics", "Optional: keep action counts only on this device, without identifiers, content, browsing history or automatic transmission. Counts do not distinguish accounts on this device.", "Allow local counts", "No counts recorded. Academy progress and missions are unaffected.", "Actions since enabling or last reset. These are not unique users or conversion rates. Counts are capped at one million.", "Clear counts", "Share counts", "Cancel", "Clear these local metrics?",
        "Missions created", "Academy sessions with a first saved answer", "Academy sessions with all answers saved", "Academy summaries reached", "Manual briefing refresh requests"
    ]
}

struct NativeProductMetricsView: View {
    let language: NativeShellLocale
    @State private var enabled = false
    @State private var counts: [NativeProductEvent: Int] = [:]
    @State private var report: String?
    @State private var confirmClear = false
    private let metrics = NativeProductMetrics()
    private func text(_ key: NativeProductMetricsCopy.Key) -> String {
        NativeProductMetricsCopy.text(key, language.identifier)
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(text(.detail)).foregroundStyle(.secondary)
                #if os(iOS)
                HStack(spacing: 12) {
                    Text(text(.enable))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityHidden(true)
                    Spacer(minLength: 0)
                    NativePreferenceSwitch(isOn: Binding(get: { enabled }, set: { value in
                        metrics.setEnabled(value)
                        refresh()
                    }), title: text(.enable), identifier: "native-product-metrics-opt-in")
                    .frame(width: 62, height: 44)
                }
                #else
                Toggle(text(.enable), isOn: Binding(get: { enabled }, set: { value in
                    metrics.setEnabled(value)
                    refresh()
                }))
                .accessibilityIdentifier("native-product-metrics-opt-in")
                #endif
            }
            if enabled {
                Section {
                    Text(text(.countDescription)).font(.footnote).foregroundStyle(.secondary)
                    ForEach(NativeProductEvent.allCases, id: \.self) { event in
                        LabeledContent(NativeProductMetricsCopy.label(event, language.identifier),
                                       value: (counts[event] ?? 0).formatted(.number.locale(language.locale)))
                            .accessibilityIdentifier("native-product-metrics-\(event.rawValue)")
                    }
                }
                Section {
                    if let report {
                        ShareLink(item: report) { Label(text(.share), systemImage: "square.and.arrow.up") }
                            .accessibilityIdentifier("native-product-metrics-share")
                    }
                    Button(text(.clear), role: .destructive) { confirmClear = true }
                        .disabled(report == nil)
                        .accessibilityIdentifier("native-product-metrics-clear")
                }
            } else {
                Text(text(.off)).foregroundStyle(.secondary)
            }
        }
        .navigationTitle(text(.title))
        .onAppear { refresh() }
        .confirmationDialog(text(.confirm), isPresented: $confirmClear, titleVisibility: .visible) {
            Button(text(.clear), role: .destructive) { metrics.clear(); refresh() }
            Button(text(.cancel), role: .cancel) {}
        }
    }

    private func refresh() {
        enabled = metrics.enabled
        counts = metrics.counts
        report = metrics.report
    }
}
