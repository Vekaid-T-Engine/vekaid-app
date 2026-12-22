import SwiftUI

struct NativeSecurityEvidenceView: View {
    let language: NativeShellLocale

    static func title(_ language: NativeShellLocale) -> String {
        NativeSecurityEvidenceCopy.text(.title, language.identifier)
    }

    private func copy(_ key: NativeSecurityEvidenceCopy.Key) -> String {
        NativeSecurityEvidenceCopy.text(key, language.identifier)
    }

    var body: some View {
        VEKAIDSignatureList {
            VEKAIDSection(copy(.audit)) {
                LabeledContent("OWASP ZAP", value: NativeSecurityEvidence.date)
                LabeledContent(copy(.urls), value: number(NativeSecurityEvidence.urls))
                LabeledContent(copy(.passed), value: number(NativeSecurityEvidence.passedRules))
                LabeledContent(copy(.warnings), value: number(NativeSecurityEvidence.warnings))
                LabeledContent(copy(.failed), value: number(NativeSecurityEvidence.failedRules))
                if !NativeSecurityEvidence.workflowSucceeded {
                    Text(NativeSecurityEvidenceCopy.workflowFailure(language: language))
                        .font(.subheadline)
                        .accessibilityIdentifier("native-security-workflow-outcome")
                }
                Text(copy(.passive))
                    .foregroundStyle(VEKAIDTheme.muted)
                Text(copy(.bandit))
                    .foregroundStyle(VEKAIDTheme.muted)
            }
            VEKAIDSection(copy(.evidence)) {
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
            VEKAIDSection(copy(.review)) {
                ForEach(NativeSecurityEvidence.ReviewItem.allCases, id: \.self) { item in
                    Text(reviewTitle(item))
                }
            }
            Section {
                Text(copy(.historic))
                    .foregroundStyle(VEKAIDTheme.muted)
            }
        }
        .navigationTitle(Self.title(language))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func number(_ count: Int) -> String { count.formatted(.number.locale(language.locale)) }

    private func linkTitle(_ item: NativeSecurityEvidence.EvidenceLink) -> String {
        switch item {
        case .reference: return copy(.original)
        case .history: return copy(.history)
        case .remediation: return copy(.remedies)
        }
    }

    private func reviewTitle(_ item: NativeSecurityEvidence.ReviewItem) -> String {
        switch item {
        case .antiClickjacking: return copy(.clicks)
        case .cache: return copy(.cache)
        case .privateIPDisclosure: return copy(.addresses)
        default: return item.rawValue
        }
    }
}
