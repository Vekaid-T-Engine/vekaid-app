import Foundation
import SwiftUI
import WidgetKit

private struct DailyQuestion: Decodable {
    let id: Int
    let title: String
    let question: String
    let correct: String
}

private struct PracticePack: Decodable {
    struct Domain: Decodable { let questions: [DailyQuestion] }
    let languages: [String: [Domain]]
}

private struct DailyEntry: TimelineEntry {
    let date: Date
    let item: DailyQuestion?
    let reveal: Bool
}

private struct DailyProvider: TimelineProvider {
    static var french: Bool { Locale.current.language.languageCode?.identifier == "fr" }

    private func entries(at now: Date) -> [DailyEntry] {
        let calendar = Calendar.autoupdatingCurrent
        let today = calendar.startOfDay(for: now)
        guard let url = Bundle.main.url(forResource: "Academy-practice-v1", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pack = try? JSONDecoder().decode(PracticePack.self, from: data),
              let domains = pack.languages[Self.french ? "fr" : "en"] else {
            return [DailyEntry(date: now, item: nil, reveal: false)]
        }
        let items = domains.flatMap { $0.questions }
        guard !items.isEmpty else { return [DailyEntry(date: now, item: nil, reveal: false)] }
        var result: [DailyEntry] = []
        for offset in 0..<3 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let evening = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day) else { continue }
            let ordinal = calendar.ordinality(of: .day, in: .era, for: day) ?? 1
            let item = items[((ordinal % items.count) * 37) % items.count]
            result.append(DailyEntry(date: max(now, day), item: item, reveal: now >= evening))
            if evening > now { result.append(DailyEntry(date: evening, item: item, reveal: true)) }
        }
        return result.isEmpty ? [DailyEntry(date: now, item: nil, reveal: false)] : result
    }

    func placeholder(in context: Context) -> DailyEntry {
        DailyEntry(date: Date(), item: DailyQuestion(id: 0, title: "DNS", question: Self.french ? "À quoi sert le DNS ?" : "What does DNS do?", correct: ""), reveal: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyEntry) -> Void) {
        completion(entries(at: Date()).first ?? placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyEntry>) -> Void) {
        let now = Date()
        let values = entries(at: now)
        let refresh = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now))
        completion(Timeline(entries: values, policy: .after(refresh ?? now.addingTimeInterval(3600))))
    }
}

private struct LessonCard: View {
    let entry: DailyEntry
    private var fr: Bool { DailyProvider.french }
    var body: some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { Color(uiColor: .secondarySystemBackground) }
        } else {
            content.padding()
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let item = entry.item {
                Text(verbatim: "VEKAID · " + item.title).font(.caption.bold()).lineLimit(1)
                Text(verbatim: item.question).font(.subheadline).lineLimit(4)
                Text(verbatim: entry.reveal ? item.correct : (fr ? "Réponse à 18 h" : "Answer at 6 PM"))
                    .font(.caption.bold()).foregroundStyle(.secondary).lineLimit(3)
            } else {
                Text(fr ? "Exercice indisponible" : "Exercise unavailable")
            }
        }
        .minimumScaleFactor(0.85)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@main
struct AcademyWidgets: WidgetBundle {
    var body: some Widget {
        AcademyWidget()
        if #available(iOS 16.2, *) {
            AcademyProgressWidget()
        }
    }
}

struct AcademyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "VEKAID.Academy.Daily", provider: DailyProvider()) { entry in
            LessonCard(entry: entry)
                .widgetURL(entry.item.flatMap { item in
                    item.id > 0 ? URL(string: "vekaid-academy://practice/\(item.id)") : nil
                })
        }
        .configurationDisplayName("VEKAID Academy")
        .description(DailyProvider.french ? "Une question par jour, sa réponse le soir." : "A daily question with an evening answer.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
