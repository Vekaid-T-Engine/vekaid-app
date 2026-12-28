import SwiftUI

/// A read-only reference, independent of answers and progress.
struct AcademyKnowledgeLibrary: View {
    let language: AcademyLanguage
    let lessons: [AcademyLesson]
    @State private var query = ""
    @State private var topic = ""
    private var topics: [String] { Set(lessons.map(\.topic)).sorted() }
    private var matches: [AcademyLesson] {
        lessons.filter { (topic.isEmpty || $0.topic == topic) &&
            language.matches(query, in: [$0.title, $0.topic, $0.explanation, $0.practice, $0.question, $0.correct] + $0.searchTerms) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }
    var body: some View {
        let results = matches
        return VEKAIDSignatureList(editorial: true) {
            Section {
                Text(AcademyBrowserCopy.text(.readOnly, locale: language.locale))
                    .foregroundStyle(.secondary)
                if language.locale != "fr" && language.locale != "en" {
                    Text(language.text("Certaines fiches restent en français.")).font(.footnote)
                }
                Picker(AcademyBrowserCopy.text(.topics, locale: language.locale), selection: $topic) {
                    Text(language.text("Toutes les ressources")).tag("")
                    ForEach(topics, id: \.self) { Text($0).tag($0) }
                }
            }
            Section {
                if results.isEmpty { Text(language.text("Aucun résultat")) }
                ForEach(results) { lesson in
                    NavigationLink {
                        NativeProductCanvas {
                            NativeProductGroup(language.text("Comprendre")) {
                                Text(lesson.explanation).textSelection(.enabled)
                            }
                            NativeProductGroup(language.text("Vérifier")) {
                                Text(lesson.question)
                                DisclosureGroup(AcademyBrowserCopy.text(.reveal, locale: language.locale)) {
                                    Text(lesson.correct).textSelection(.enabled)
                                }
                            }
                            NativeProductGroup(language.text("Pratiquer")) {
                                Text(lesson.practice).textSelection(.enabled)
                            }
                            if let reference = lesson.reference {
                                Link(language.text("Source") + " · " + (reference.host ?? reference.absoluteString), destination: reference)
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
        .navigationTitle(AcademyBrowserCopy.text(.dictionary, locale: language.locale))
        .searchable(text: $query, prompt: Text(language.text("Rechercher une compétence")))
    }
}
