import SwiftUI

/// A searchable directory keeps the Academy home short even as the bank grows.
struct AcademyPracticeBrowser<Destination: View>: View {
    let language: AcademyLanguage
    let domains: [AcademyPracticeDomain]
    @Binding var progress: AcademyProgress
    var preferredDomainIDs: [String] = []
    let destination: (AcademyLesson, [AcademyLesson]) -> Destination
    @State private var query = ""
    @State private var size = 20
    @State private var selected = Set<String>()

    private func title(_ key: AcademyBrowserCopy.Key) -> String {
        AcademyBrowserCopy.text(key, locale: language.locale)
    }
    private func number(_ value: Int) -> String {
        value.formatted(.number.locale(Locale(identifier: language.locale)))
    }
    private var filtered: [AcademyPracticeDomain] {
        domains.filter { domain in
            language.matches(query, in: [domain.title(language), domain.id]) ||
                domain.questions.contains { language.matches(query, in: [$0.title, $0.explanation] + $0.searchTerms) }
        }
    }

    private var topicChoices: some View {
        VEKAIDSignatureList(editorial: true) {
            Button { selected.removeAll() } label: {
                Label(language.text("Toutes les ressources"), systemImage: selected.isEmpty ? "checkmark.circle.fill" : "circle")
                    .frame(minHeight: 48)
            }
            .accessibilityAddTraits(selected.isEmpty ? .isSelected : [])
            .accessibilityIdentifier("academy-mixed-all")
            ForEach(domains) { domain in
                Toggle(domain.title(language), isOn: Binding(
                    get: { selected.contains(domain.id) },
                    set: { enabled in
                        if enabled { selected.insert(domain.id) } else { selected.remove(domain.id) }
                    }
                ))
                .frame(minHeight: 48)
                .accessibilityIdentifier("academy-mixed-topic-\(domain.id)")
            }
        }
        .navigationTitle(title(.choose))
    }

    /// One explainable next step, derived from saved reviews only. It never
    /// changes grading, progress storage, or certification status.
    @ViewBuilder
    private var masteryRecommendation: some View {
        if let recommendation = AcademyMastery.recommendation(
            domains: domains, progress: progress, preferredDomainIDs: preferredDomainIDs),
           let domain = domains.first(where: { $0.id == recommendation.snapshot.domainID }) {
            let queue = AcademySession.daily(lessons: domain.questions, progress: progress)
            Section(AcademyMasteryCopy.section(locale: language.locale)) {
                if let first = queue.first {
                    NavigationLink { destination(first, queue) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Label(domain.title(language), systemImage: "scope")
                                .font(.headline)
                            Text(AcademyMasteryCopy.reason(recommendation.reason, locale: language.locale))
                                .font(.subheadline).foregroundStyle(.secondary)
                            Text(AcademyMasteryCopy.level(recommendation.snapshot.level, locale: language.locale)
                                 + " · \(number(recommendation.snapshot.studied)) / \(number(recommendation.snapshot.total))")
                                .font(.caption).foregroundStyle(.secondary)
                            ProgressView(value: recommendation.snapshot.coverage)
                                .tint(VEKAIDTheme.accessibleAccent)
                        }
                        .frame(minHeight: 48)
                    }
                    .accessibilityIdentifier("academy-mastery-next-\(domain.id)")
                }
            }
        }
    }

    private var mixedQuiz: some View {
        let pool = AcademyPracticeBank.quizPool(core: language.lessons, domains: domains, selected: selected)
        let mix = AcademyPracticeBank.mixed(lessons: pool, progress: progress, limit: size)
        return Section(title(.quiz)) {
            Text(title(.order)).foregroundStyle(.secondary)
            NavigationLink { topicChoices } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title(.choose))
                    Text(selected.isEmpty ? language.text("Toutes les ressources")
                         : domains.filter { selected.contains($0.id) }.map { $0.title(language) }.joined(separator: " · "))
                        .font(.subheadline).foregroundStyle(.secondary)
                }.frame(minHeight: 48)
            }.accessibilityIdentifier("academy-mixed-choose")
            Picker(title(.size), selection: $size) {
                ForEach([10, 20, 50], id: \.self) { Text(number($0)).tag($0) }
            }
            if let first = mix.first {
                NavigationLink { destination(first, mix) } label: {
                    Label(title(.start) + " (\(number(mix.count)))", systemImage: "play.fill")
                        .frame(minHeight: 48)
                }.accessibilityIdentifier("academy-mixed-start")
            }
        }
    }

    var body: some View {
        let results = filtered
        return VEKAIDSignatureList(editorial: true) {
            masteryRecommendation
            mixedQuiz
            Section(title(.topics)) {
                if results.isEmpty { Text(language.text("Aucun résultat")) }
                ForEach(results) { domain in
                    let done = domain.questions.filter { progress.reviews[$0.id]?.correct == true }.count
                    let studied = domain.questions.filter { progress.reviews[$0.id] != nil }.count
                    let queue = AcademySession.daily(lessons: domain.questions, progress: progress)
                    if let first = queue.first {
                        NavigationLink { destination(first, queue) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(domain.title(language)).font(.headline)
                                Text(title(.studied) + " · \(number(studied)) / \(number(domain.questions.count))")
                                    .font(.caption).foregroundStyle(.secondary)
                                Text(title(.correct) + " · \(number(done)) / \(number(domain.questions.count))")
                                    .font(.caption).foregroundStyle(.secondary)
                                ProgressView(value: Double(done), total: Double(domain.questions.count))
                                    .tint(VEKAIDTheme.accessibleAccent)
                            }
                        }.accessibilityIdentifier("academy-practice-catalog-\(domain.id)")
                    }
                }
            }
        }
        .navigationTitle(title(.topics))
        .searchable(text: $query, prompt: Text(language.text("Rechercher une compétence")))
    }
}
