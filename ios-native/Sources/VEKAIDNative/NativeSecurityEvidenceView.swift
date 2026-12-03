import SwiftUI

struct NativeSecurityEvidenceView: View {
    let language: NativeShellLocale

    static func title(_ language: NativeShellLocale) -> String {
        language.identifier == "fr" ? "Centre de sécurité" : "Security Center"
    }

    private func tr(_ fr: String, _ en: String) -> String { language.identifier == "fr" ? fr : en }

    var body: some View {
        List {
            Section(tr("Audit Web de référence", "Reference web audit")) {
                LabeledContent("OWASP ZAP", value: NativeSecurityEvidence.date)
                LabeledContent(tr("URL examinées", "URLs checked"), value: number(NativeSecurityEvidence.urls))
                LabeledContent(tr("Contrôles réussis", "Passed rules"), value: number(NativeSecurityEvidence.passedRules))
                LabeledContent(tr("Avertissements", "Warnings"), value: number(NativeSecurityEvidence.warnings))
                LabeledContent(tr("Règles FAIL", "Failed rules"), value: number(NativeSecurityEvidence.failedRules))
                if !NativeSecurityEvidence.workflowSucceeded {
                    Text(tr("GitHub a marqué cette exécution en échec (code \(NativeSecurityEvidence.workflowExitCode)). Zéro règle FAIL ne signifie pas que le workflow a réussi.",
                            "GitHub marked this run as failed (exit code \(NativeSecurityEvidence.workflowExitCode)). Zero failed rules does not mean the workflow passed."))
                        .font(.subheadline)
                        .accessibilityIdentifier("native-security-workflow-outcome")
                }
                Text(tr("Scan passif sur une copie locale du site. Les avertissements ne sont pas des vulnérabilités confirmées. Aucun résultat de test actif n’est présenté ici.",
                        "Passive scan of a local copy of the site. Warnings are not confirmed vulnerabilities. No active test result is presented here."))
                    .foregroundStyle(VEKAIDTheme.muted)
                Text(tr("Le scan Bandit de référence était incomplet ; le contrôle corrigé est documenté dans la PR nº 103.",
                        "The reference Bandit scan was incomplete; the corrected check is documented in PR #103."))
                    .foregroundStyle(VEKAIDTheme.muted)
            }
            Section(tr("Preuves publiques", "Public evidence")) {
                ForEach(NativeSecurityEvidence.EvidenceLink.allCases, id: \.self) { item in
                    if let url = item.url {
                        Link(destination: url) {
                            Label(linkTitle(item), systemImage: "arrow.up.right.square")
                                .frame(minHeight: 44, alignment: .leading)
                        }
                        .accessibilityIdentifier("native-security-link-\(item.rawValue)")
                    }
                }
            }
            Section(tr("Points à vérifier", "Review items")) {
                ForEach(NativeSecurityEvidence.ReviewItem.allCases, id: \.self) { item in
                    Text(reviewTitle(item))
                }
            }
            Section {
                Text(tr("Ce rapport historique ne mesure pas votre appareil. Cet écran ne lance aucun scan.",
                        "This historical report does not measure your device. This screen does not launch scans."))
                    .foregroundStyle(VEKAIDTheme.muted)
            }
        }
        .navigationTitle(Self.title(language))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func number(_ count: Int) -> String { count.formatted(.number.locale(language.locale)) }

    private func linkTitle(_ item: NativeSecurityEvidence.EvidenceLink) -> String {
        switch item {
        case .reference: return tr("Rapport original", "Original report")
        case .history: return tr("Historique des analyses", "Scan history")
        case .remediation: return tr("Suivi des corrections", "Remediation tracking")
        }
    }

    private func reviewTitle(_ item: NativeSecurityEvidence.ReviewItem) -> String {
        switch item {
        case .antiClickjacking: return tr("Protection contre le détournement de clic", item.rawValue)
        case .cache: return tr("Mise en cache", item.rawValue)
        case .privateIPDisclosure: return tr("Divulgation d’adresses IP privées", item.rawValue)
        default: return item.rawValue
        }
    }
}
