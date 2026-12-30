import Foundation

struct DailyPracticeRoute: Identifiable {
    let id: Int

    init?(url: URL) {
        let prefix = "vekaid-academy://practice/"
        let value = url.absoluteString
        guard value.hasPrefix(prefix), value.utf8.count == prefix.utf8.count + 4,
              let number = Int(value.dropFirst(prefix.count)),
              value == prefix + String(number),
              let domains = try? AcademyPracticeBank.domains(locale: "en"),
              domains.contains(where: { $0.questions.contains(where: { $0.id == number }) })
        else { return nil }
        id = number
    }
}
