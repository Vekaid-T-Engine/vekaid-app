import SwiftUI

enum AcademySafetyExercise: String, CaseIterable, Identifiable {
    case phishing, privacy
    var id: String { rawValue }

    func source(french: Bool) -> String {
        switch self {
        case .phishing: return "https://phishingquiz.withgoogle.com/?hl=" + (french ? "fr" : "en")
        case .privacy: return "https://www.cybermalveillance.gouv.fr/medias/2024/07/Quiz-1.pdf"
        }
    }

    /// Stable identity for saved evidence, independent of the language and external URL.
    var evidenceReference: String {
        switch self {
        case .phishing: return "vekaid-exercise:phishing-awareness-v1"
        case .privacy: return "vekaid-exercise:privacy-awareness-v1"
        }
    }

    /// Legacy saved records used the external URL, including its locale variant.
    /// Keep them discoverable without rewriting the evidence or its review fingerprint.
    var evidenceReferences: Set<String> {
        [evidenceReference, source(french: true), source(french: false)]
    }

    func title(_ fr: Bool) -> String {
        switch self {
        case .phishing: return fr ? "Reconnaître un message frauduleux" : "Spot a fraudulent message"
        case .privacy: return fr ? "Protéger ses données personnelles" : "Protect personal data"
        }
    }

    func task(_ fr: Bool) -> String {
        switch self {
        case .phishing:
            return fr ? "Utilise une identité fictive dans le quiz. Relève deux indices qui ont guidé ta décision et explique comment vérifier le message par un autre canal." : "Use fictional details in the quiz. Record two clues behind your decision and explain how you would verify the message through another channel."
        case .privacy:
            return fr ? "Réponds au quiz sur papier. Pour un profil fictif, relève deux informations trop visibles et propose un réglage de confidentialité pour chacune." : "Answer the French quiz on paper. Identify two overshared details on a fictional profile and suggest a privacy setting for each."
        }
    }
}

struct AcademySafetyExercises: View {
    let language: NativeShellLocale
    private var fr: Bool { language.identifier == "fr" }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                NavigationLink {
                    AcademyTicketLab(language: language)
                } label: {
                    Label(fr ? "Atelier hors ligne · Anonymiser un ticket" : "Offline lab · Redact a ticket", systemImage: "doc.viewfinder")
                }
            }
            Section {
                Text(fr ? "Les ressources s’ouvrent hors de VEKAID. N’utilise aucune donnée réelle. Le résultat est déclaré par toi et ne vaut pas certification." : "Resources open outside VEKAID. Use no real personal data. Results are self-reported and do not constitute certification.")
            }
            ForEach(AcademySafetyExercise.allCases) { exercise in
                Section {
                    Text(exercise.title(fr)).font(.headline)
                    Text(exercise.task(fr))
                    if let url = URL(string: exercise.source(french: fr)) {
                        Link(destination: url) {
                            Label(exercise == .phishing ? "Jigsaw · Google" : "Cybermalveillance.gouv.fr · PDF (FR)", systemImage: "arrow.up.right.square")
                        }
                        .buttonStyle(.borderless)
                    }
                    NavigationLink {
                        NativeLessonEvidenceView(exercise: exercise, language: language)
                    } label: {
                        Label(fr ? "Documenter mon exercice" : "Document my exercise", systemImage: "doc.text")
                    }
                }
            }
        }
        .navigationTitle(fr ? "Exercices de cybersécurité" : "Cybersecurity exercises")
    }
}
