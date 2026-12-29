import SwiftUI

/// A read-only reference, independent of answers and progress.
struct AcademyKnowledgeLibrary: View {
    let language: AcademyLanguage
    let lessons: [AcademyLesson]
    @State private var query = ""
    @State private var topic = ""
    @State private var glossaryExpanded = false

    init(language: AcademyLanguage, lessons: [AcademyLesson], initialQuery: String = "") {
        self.language = language
        self.lessons = lessons
        _query = State(initialValue: initialQuery)
    }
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
            let terms = NativeCodeIntelligence.learningGlossaryEntries(locale: language.locale).filter {
                query.isEmpty || $0.term.localizedStandardContains(query) || $0.definition.localizedStandardContains(query)
            }
            if !terms.isEmpty && topic.isEmpty {
                Section {
                    DisclosureGroup(NativeCodeRuleBook.text("Glossaire technique", "Technical glossary", locale: language.locale), isExpanded: Binding(get: { !query.isEmpty || glossaryExpanded }, set: { glossaryExpanded = $0 })) {
                        if language.locale != "fr" && language.locale != "en" {
                            Text("English definitions · Définitions en anglais").font(.caption).foregroundStyle(.secondary)
                        }
                        ForEach(terms) { term in
                            Text(verbatim: term.definition).textSelection(.enabled)
                        }
                    }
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

/// The same read-only catalogue used by Academy, opened at the selected term from any module.
struct NativeGlossaryDestination: View {
    let locale: String
    let term: String
    @State private var language: AcademyLanguage?
    @State private var lessons: [AcademyLesson] = []
    @State private var failed = false

    var body: some View {
        Group {
            if let language {
                AcademyKnowledgeLibrary(language: language, lessons: lessons, initialQuery: term)
                    .environment(\.locale, Locale(identifier: language.locale))
                    .environment(\.layoutDirection, language.locale == "ar" ? .rightToLeft : .leftToRight)
            } else if failed {
                Text(NativeWorkspaceCopy.text(.storageError, locale)).foregroundStyle(.secondary)
                // The definitions require no catalogue or network.
                ForEach(NativeCodeIntelligence.learningGlossaryEntries(term, locale: locale)) { item in
                    Text(verbatim: item.definition).textSelection(.enabled)
                }
            } else { ProgressView() }
        }
        .task {
            guard language == nil else { return }
            do {
                let index = try AcademyCatalog.index()
                let code = AcademyCatalog.preferredLocale(locale, supported: index.locales)
                let pack = try AcademyCatalog.language(code, index: index)
                lessons = pack.lessons + ((try? AcademyPracticeBank.domains(locale: code)) ?? []).flatMap(\.questions)
                language = pack
            } catch { failed = true }
        }
    }
}
