import SwiftUI
import Foundation

/// Source-grounded reflection, not an automatically marked quiz. Each question
/// names an actual article section and reveals its original editorial explanation.
struct NativeBriefingStudyView: View {
    let article: NativeBriefingArticle
    let content: NativeBriefingContent
    let controlLanguage: String
    @State private var answers: [Int: String] = [:]
    @State private var revealed: Set<Int> = []
    private var fr: Bool { controlLanguage == "fr" }
    private func tr(_ a: String, _ b: String) -> String { fr ? a : b }

    var body: some View {
        let allSections = content.sections
        let groundedIndices = allSections.indices.filter { allSections[$0].isValid }
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(content.title).font(.title2.bold())
                LabeledContent(tr("Date indiquée par la fiche", "Date recorded on article"), value: article.date)
                LabeledContent(tr("Source", "Source"), value: article.displaySource)
                Text(tr("La date de la fiche ne prouve pas à elle seule la date de chaque événement. Les explications ci-dessous reprennent les sections réellement disponibles, sans ajouter de faits.", "The article date alone does not establish the date of every event. The explanations below use the available article sections without adding facts.")).font(.footnote).foregroundStyle(.secondary)
                Link(destination: article.url) { Label(tr("Consulter la source originale", "Read the original source"), systemImage: "arrow.up.right.square") }
            }
            if let summary = content.groundedSummary {
                Section(tr("Résumer avec mes mots", "Summarize in my own words")) {
                    reflection(index: -1, title: tr("Que s’est-il passé et pourquoi cela mérite-t-il ton attention ?", "What happened, and why does it deserve your attention?"), answer: summary)
                }
            }
            if !content.hasGroundedContent {
                Section {
                    Text(tr("Cette fiche ne contient aucune réponse source vérifiable. Aucune question de réflexion n’est proposée plutôt que d’en inventer une.", "This card has no verifiable source answer. No reflection question is shown instead of inventing one."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .accessibilityIdentifier("native-briefing-study-no-source-answer")
                }
            }
            ForEach(groundedIndices, id: \.self) { index in
                let section = allSections[index]
                Section {
                    reflection(index: index, title: tr("Comment expliquerais-tu cette partie à quelqu’un qui découvre le sujet ?", "How would you explain this section to someone new to the subject?"), answer: section.body)
                } header: { Text(section.heading) }
            }
            Section {
                Text(tr("Les réponses restent dans cet écran. Compare-les toi-même aux explications et à la source : ce n’est ni une note automatique ni une certification.", "Answers remain in this screen. Compare them yourself with the explanations and source: this is neither an automatic grade nor a certification.")).font(.caption).foregroundStyle(.secondary)
                Button(tr("Recommencer", "Start again")) { answers.removeAll(); revealed.removeAll() }
            }
        }
        .navigationTitle(tr("Comprendre l’actualité", "Understand the news"))
    }

    @ViewBuilder private func reflection(index: Int, title: String, answer: String) -> some View {
        Text(title).font(.headline)
        TextEditor(text: Binding(get: { answers[index] ?? "" }, set: { answers[index] = String($0.prefix(1500)) }))
            .frame(minHeight: 90).accessibilityLabel(title)
        Button(revealed.contains(index) ? tr("Masquer l’explication", "Hide explanation") : tr("Comparer à l’article", "Compare with article")) {
            if revealed.contains(index) { revealed.remove(index) } else { revealed.insert(index) }
        }
        if revealed.contains(index) {
            Text(answer).textSelection(.enabled)
        }
    }
}
