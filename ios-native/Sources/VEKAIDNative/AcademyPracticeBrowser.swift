import SwiftUI

/// A searchable directory keeps the Academy home short even as the bank grows.
struct AcademyPracticeBrowser<Destination: View>: View {
    let language: AcademyLanguage
    let domains: [AcademyPracticeDomain]
    @Binding var progress: AcademyProgress
    let destination: (AcademyLesson, [AcademyLesson]) -> Destination
    @State private var query = ""
    @State private var size = 20
    private var fr: Bool { language.locale == "fr" }
    private var filtered: [AcademyPracticeDomain] {
        domains.filter { domain in
            language.matches(query, in: [domain.title(language), domain.id]) ||
                domain.questions.contains { language.matches(query, in: [$0.title, $0.explanation] + $0.searchTerms) }
        }
    }
    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section(fr ? "Quiz transversal" : "Mixed quiz") {
                Text(fr ? "Mélange les domaines. Les notions inédites passent avant les révisions dues, puis les plus anciennes." : "Mix topics. Unseen cards come before due reviews, then older reviews.").foregroundStyle(.secondary)
                Picker(fr ? "Nombre de questions" : "Question count", selection: $size) {
                    ForEach([10, 20, 50], id: \.self) { Text(String($0)).tag($0) }
                }
                let mix = AcademyPracticeBank.mixed(lessons: language.lessons + domains.flatMap(\.questions), progress: progress, limit: size)
                if let first = mix.first {
                    NavigationLink { destination(first, mix) } label: {
                        Label(fr ? "Commencer le quiz" : "Start mixed quiz", systemImage: "play.fill")
                    }.accessibilityIdentifier("academy-mixed-start")
                }
            }
            Section(fr ? "Choisir un domaine" : "Choose a topic") {
                if filtered.isEmpty { Text(fr ? "Aucun domaine trouvé." : "No topics found.") }
                ForEach(filtered) { domain in
                    let done = domain.questions.filter { progress.reviews[$0.id]?.correct == true }.count
                    let studied = domain.questions.filter { progress.reviews[$0.id] != nil }.count
                    let queue = AcademySession.daily(lessons: domain.questions, progress: progress)
                    if let first = queue.first {
                        NavigationLink { destination(first, queue) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(domain.title(language)).font(.headline)
                                Text("\(studied) / \(domain.questions.count) " + (fr ? "étudiées" : "studied")).font(.caption).foregroundStyle(.secondary)
                                Text("\(done) / \(domain.questions.count) " + (fr ? "correctes à la dernière réponse" : "correct on last answer")).font(.caption).foregroundStyle(.secondary)
                                ProgressView(value: Double(done), total: Double(domain.questions.count))
                                    .tint(VEKAIDTheme.accessibleAccent)
                            }
                        }.accessibilityIdentifier("academy-practice-catalog-\(domain.id)")
                    }
                }
            }
        }
        .navigationTitle(fr ? "Domaines IT" : "IT topics")
        .searchable(text: $query, prompt: Text(fr ? "Chercher un domaine ou une notion" : "Find a topic or concept"))
    }
}
