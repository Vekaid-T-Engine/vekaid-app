import Foundation
import SwiftUI
import WidgetKit

private struct DailyQuestion: Decodable {
    let id: Int
    let title: String
    let question: String
    let correct: String
    let explanation: String?
    let practice: String?
}

private struct PracticePack: Decodable {
    struct Domain: Decodable { let questions: [DailyQuestion] }
    let schema: Int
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
        func questions(_ resource: String) -> [DailyQuestion] {
            guard let url = Bundle.main.url(forResource: resource, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let pack = try? JSONDecoder().decode(PracticePack.self, from: data),
                  pack.schema == 1, let domains = pack.languages[Self.french ? "fr" : "en"] else { return [] }
            return domains.flatMap { $0.questions }
        }
        let base = questions("Academy-practice-v1")
        let combined = base + questions("Academy-practice-v2")
        let items = combined.count <= 951 && Set(combined.map(\.id)).count == combined.count &&
            combined.allSatisfy({ (1000..<10000).contains($0.id) }) ? combined : base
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
        DailyEntry(date: Date(), item: DailyQuestion(id: 0, title: "DNS", question: Self.french ? "À quoi sert le DNS ?" : "What does DNS do?", correct: "", explanation: nil, practice: nil), reveal: false)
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
    @Environment(\.widgetFamily) private var family
    let entry: DailyEntry
    private var fr: Bool { DailyProvider.french }
    var body: some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { Color(red: 0.075, green: 0.09, blue: 0.115) }
        } else {
            content.padding().background(Color(red: 0.075, green: 0.09, blue: 0.115))
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let item = entry.item {
                Text(verbatim: "VEKAID · " + item.title).font(.caption.bold()).foregroundStyle(Color(red: 0.63, green: 0.78, blue: 0.92)).lineLimit(1)
                Text(verbatim: item.question).font(.subheadline).lineLimit(4)
                Text(verbatim: entry.reveal ? item.correct : (fr ? "Réponse à 18 h" : "Answer at 6 PM"))
                    .font(.caption.bold()).foregroundStyle(Color.white.opacity(0.86)).lineLimit(3)
                if family == .systemLarge, let detail = entry.reveal ? item.explanation : item.practice {
                    Divider().overlay(Color.white.opacity(0.22))
                    Text(entry.reveal ? (fr ? "Pourquoi ?" : "Why?") : (fr ? "Mise en pratique" : "Try it"))
                        .font(.caption.bold())
                    Text(verbatim: detail).font(.caption).lineLimit(5)
                }
            } else {
                Text(fr ? "Exercice indisponible" : "Exercise unavailable")
            }
        }
        .foregroundStyle(Color.white)
        .minimumScaleFactor(0.85)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@main
struct AcademyWidgets: WidgetBundle {
    var body: some Widget {
        AcademyWidget()
        BriefingWidget()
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


// The same public edition decoder, bounded transport and last-good cache as the app.
// Extension storage is separate; no account, token, personal preference or App Group.
private struct BriefingWidgetEntry: TimelineEntry {
    let date: Date
    let publishedAt: Date?
    let title: String?
    let summary: String?
    let source: String?
    let language: String?
    let count: Int
    let dotCount: Int
    let current: Bool

    init(date: Date, edition: NativeBriefingEdition?) {
        self.date = date
        publishedAt = edition?.generatedAt
        let article = edition?.items.first
        let content = article?.localized(NativeBriefingEdition.locale(Locale.current.identifier))
        title = content?.title
        summary = content?.summary
        source = article?.displaySource
        language = content?.language
        count = edition?.verifiedArticleCount ?? 0
        dotCount = edition?.items.filter(\.isDot).count ?? 0
        current = edition?.isCurrent(now: date) ?? false
    }
}

private struct BriefingWidgetProvider: TimelineProvider {
    private static let repository = NativeBriefingRepository()

    func placeholder(in context: Context) -> BriefingWidgetEntry {
        BriefingWidgetEntry(date: Date(), edition: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (BriefingWidgetEntry) -> Void) {
        Task {
            let now = Date()
            let reading = await Self.repository.offline(now: now)
            completion(BriefingWidgetEntry(date: now, edition: reading?.edition))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BriefingWidgetEntry>) -> Void) {
        Task {
            let now = Date()
            // Public read only. The repository refuses redirects, caps data, rejects stale
            // network editions and preserves the last verified edition if fetching fails.
            let update = try? await Self.repository.refresh(now: now)
            let reading: NativeBriefingRead?
            if let current = update?.reading { reading = current }
            else { reading = await Self.repository.offline(now: now) }
            let entry = BriefingWidgetEntry(date: now, edition: reading?.edition)
            var entries = [entry]
            var refresh = now.addingTimeInterval(entry.current ? 3 * 3600 : 3600)
            if entry.current, let edition = reading?.edition {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
                let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
                    ?? now.addingTimeInterval(24 * 3600)
                let staleAt = min(midnight, edition.generatedAt.addingTimeInterval(24 * 3600)).addingTimeInterval(1)
                if staleAt > now {
                    entries.append(BriefingWidgetEntry(date: staleAt, edition: edition))
                    refresh = min(refresh, staleAt)
                }
            }
            // WidgetKit can defer requested refreshes. The dated stale entry remains explicit.
            completion(Timeline(entries: entries, policy: .after(refresh)))
        }
    }
}

private struct BriefingWidgetCard: View {
    let entry: BriefingWidgetEntry
    @Environment(\.widgetFamily) private var family
    private var fr: Bool { DailyProvider.french }
    private let graphite = Color(red: 0.075, green: 0.09, blue: 0.115)
    private let titanium = Color(red: 0.63, green: 0.78, blue: 0.92)

    var body: some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { graphite }
        } else {
            content.padding().background(graphite)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Label("VEKAID", systemImage: "newspaper").font(.caption.bold()).foregroundStyle(titanium)
                Spacer()
                Text(entry.publishedAt == nil ? (fr ? "Indisponible" : "Unavailable") : (entry.current ? (fr ? "Aujourd’hui" : "Today") : (fr ? "Édition précédente" : "Previous edition")))
                    .font(.caption2.weight(.semibold))
            }
            if let date = entry.publishedAt, let title = entry.title {
                HStack(spacing: 4) {
                    Text(date, style: .date)
                    Text("· \(entry.count)/15 · Dot \(entry.dotCount)")
                }.font(.caption2).foregroundStyle(Color.white.opacity(0.75))
                Text(title).font(.subheadline.bold()).lineLimit(family == .systemLarge ? 4 : 2)
                if family == .systemLarge, let summary = entry.summary {
                    Text(summary).font(.caption).lineLimit(5)
                }
                if let source = entry.source {
                    Text(source + (entry.language == nil ? "" : " · " + (entry.language ?? "").uppercased()))
                        .font(.caption2).foregroundStyle(Color.white.opacity(0.75)).lineLimit(1)
                }
            } else {
                Text(fr ? "Édition indisponible" : "Edition unavailable").font(.subheadline)
            }
            Spacer(minLength: 0)
            Text(fr ? "Ouvrir la veille" : "Open briefing").font(.caption2.bold()).foregroundStyle(titanium)
        }
        .foregroundStyle(Color.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct BriefingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "VEKAID.Briefing.Daily", provider: BriefingWidgetProvider()) { entry in
            BriefingWidgetCard(entry: entry).widgetURL(URL(string: "vekaid-briefing://daily"))
        }
        .configurationDisplayName(DailyProvider.french ? "VEKAID Veille" : "VEKAID Briefing")
        .description(DailyProvider.french ? "L’édition internationale vérifiée, avec date et contribution Dot." : "The verified international edition, with date and Dot contribution.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
