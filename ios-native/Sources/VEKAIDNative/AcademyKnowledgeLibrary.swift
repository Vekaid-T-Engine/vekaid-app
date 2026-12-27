import SwiftUI

/// A read-only reference, independent of answers and progress.
struct AcademyKnowledgeLibrary: View {
    let language: AcademyLanguage
    let lessons: [AcademyLesson]
    @State private var query = ""
    @State private var topic = ""
    private var fr: Bool { language.locale == "fr" }
    private var topics: [String] { Set(lessons.map(\.topic)).sorted() }
    private var matches: [AcademyLesson] {
        lessons.filter { (topic.isEmpty || $0.topic == topic) &&
            language.matches(query, in: [$0.title, $0.topic, $0.explanation, $0.practice] + $0.searchTerms) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }
    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(fr ? "Cherche un terme, lis son explication et essaie un exercice. Aucun quiz obligatoire." : "Search a term, read its explanation and try an exercise. No quiz required.")
                    .foregroundStyle(.secondary)
                if language.locale != "fr" && language.locale != "en" {
                    Text(fr ? "Certaines fiches restent en français." : "Some reference cards are available in French only.").font(.footnote)
                }
                Picker(fr ? "Domaine" : "Topic", selection: $topic) {
                    Text(fr ? "Tous les domaines" : "All topics").tag("")
                    ForEach(topics, id: \.self) { Text($0).tag($0) }
                }
            }
            Section {
                if matches.isEmpty { Text(fr ? "Aucune fiche trouvée." : "No matching cards.") }
                ForEach(matches) { lesson in
                    NavigationLink {
                        NativeProductCanvas {
                            NativeProductGroup(fr ? "Définition et contexte" : "Definition and context") {
                                Text(lesson.explanation).textSelection(.enabled)
                            }
                            NativeProductGroup(fr ? "Exercice pratique" : "Practical exercise") {
                                Text(lesson.practice).textSelection(.enabled)
                            }
                            if let reference = lesson.reference {
                                Link(fr ? "Consulter la référence" : "Read the reference", destination: reference)
                            }
                        }.navigationTitle(lesson.title).navigationBarTitleDisplayMode(.inline)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(lesson.title).font(.headline)
                            Text(lesson.topic).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(fr ? "Dictionnaire IT" : "IT knowledge library")
        .searchable(text: $query, prompt: Text(fr ? "Ex. DNS, Linux, IAM" : "e.g. DNS, Linux, IAM"))
    }
}
