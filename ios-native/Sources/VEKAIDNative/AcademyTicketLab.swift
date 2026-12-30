import SwiftUI

enum TicketLabField: String, CaseIterable, Identifiable {
    static let evidenceReference = "vekaid-lab:ticket-redaction-v1"
    case name, system, email, symptom, accessCode, reproduction
    var id: String { rawValue }
    var sensitive: Bool {
        switch self {
        case .name, .email, .accessCode: return true
        case .system, .symptom, .reproduction: return false
        }
    }

    func label(_ fr: Bool) -> String {
        switch self {
        case .name: return fr ? "Contact · Camille Exemple" : "Contact · Alex Example"
        case .system: return "Windows 11"
        case .email: return "support@example.invalid"
        case .symptom: return fr ? "Impression bloquée dans la file" : "Print job stuck in queue"
        case .accessCode: return fr ? "Code de session · FICTIF-42" : "Session code · DEMO-42"
        case .reproduction: return fr ? "Se produit avec tous les PDF" : "Occurs with every PDF"
        }
    }

    static func retained(removing removed: Set<Self>) -> [Self] {
        allCases.filter { !removed.contains($0) }
    }

    static func passes(_ removed: Set<Self>) -> Bool {
        allCases.allSatisfy { removed.contains($0) == $0.sensitive }
    }
}

struct AcademyTicketLab: View {
    let language: NativeShellLocale
    private var fr: Bool { language.identifier == "fr" }
    @State private var removed = Set<TicketLabField>()
    @State private var checked = false

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(fr ? "Ticket fictif pour un forum public. Coche les éléments à retirer. Garde le système, le symptôme et les étapes utiles. Rien ne sera envoyé." : "Fictional ticket for a public forum. Select what to remove. Keep the system, symptom and reproduction details. Nothing will be sent.")
                ForEach(TicketLabField.allCases) { field in
                    Toggle(isOn: Binding(get: { removed.contains(field) }, set: { remove in
                        checked = false
                        if remove { removed.insert(field) } else { removed.remove(field) }
                    })) { Text(verbatim: field.label(fr)) }
                }
            }
            Section {
                Text(fr ? "Aperçu après retrait" : "Redacted preview").font(.headline)
                let kept = TicketLabField.retained(removing: removed)
                if kept.isEmpty { Text(fr ? "Ticket vide" : "Empty ticket") }
                ForEach(kept) { field in Text(verbatim: field.label(fr)) }
                Button(fr ? "Vérifier mes choix" : "Check my choices") { checked = true }
                    .buttonStyle(.borderedProminent)
                if checked {
                    if TicketLabField.passes(removed) {
                        Text(fr ? "Les coordonnées et le code ont été retirés. Le problème reste reproductible." : "Contact details and the code are gone. The issue can still be reproduced.")
                        NavigationLink {
                            NativeLessonEvidenceView(ticketLab: language)
                        } label: {
                            Label(fr ? "Documenter ma démarche" : "Document my reasoning", systemImage: "doc.text")
                        }
                    } else {
                        if kept.contains(where: { $0.sensitive }) {
                            Text(fr ? "Vérifie le nom, l’adresse et le code de session. Ils ne doivent pas apparaître sur le forum." : "Check the name, email and session code. None belong on the forum.")
                        }
                        if removed.contains(where: { !$0.sensitive }) {
                            Text(fr ? "Il manque des informations utiles au diagnostic. Rétablis les détails techniques." : "Diagnostic information is missing. Restore the technical details.")
                        }
                    }
                }
                Button(fr ? "Recommencer" : "Try again") { removed.removeAll(); checked = false }
                    .buttonStyle(.borderless)
            }
        }
        .navigationTitle(fr ? "Anonymiser un ticket" : "Redact a ticket")
    }
}
