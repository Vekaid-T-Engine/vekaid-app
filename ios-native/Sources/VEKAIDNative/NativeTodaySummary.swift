enum NativeTodaySummary {
    enum Value: Equatable, Sendable {
        case loading, unavailable, count(Int)
    }

    struct Missions: Equatable {
        let active, completed: Value

        /// No graph for loading/unavailable stores. Counts describe the current local snapshot,
        /// not a fabricated timeline or data from other spaces.
        var breakdown: Breakdown? {
            guard case .count(let active) = active,
                  case .count(let completed) = completed,
                  active >= 0, completed >= 0 else { return nil }
            let (total, overflow) = active.addingReportingOverflow(completed)
            guard !overflow else { return nil }
            return Breakdown(active: active, completed: completed, total: total)
        }
    }

    struct Breakdown: Equatable {
        let active, completed, total: Int
        var activeFraction: Double { total == 0 ? 0 : Double(active) / Double(total) }
        var completedFraction: Double { total == 0 ? 0 : Double(completed) / Double(total) }
    }

    /// Missing, unreadable and truly empty stores must not look the same.
    static func missions(_ missions: [Mission], loaded: Bool, failed: Bool) -> Missions {
        guard !failed else { return Missions(active: .unavailable, completed: .unavailable) }
        guard loaded else { return Missions(active: .loading, completed: .loading) }
        let completed = missions.reduce(0) { count, mission in count + (mission.completed ? 1 : 0) }
        return Missions(active: .count(missions.count - completed), completed: .count(completed))
    }

    enum Copy: Int, CaseIterable {
        case title, evidence
    }

    static var supportedLocales: Set<String> { Set(labels.keys) }
    static func text(_ key: Copy, _ locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[key.rawValue]
    }

    private static let labels: [String: [String]] = [
        "fr": ["Sur cet appareil", "Preuves de compétences"],
        "en": ["On this device", "Skills evidence"],
        "ar": ["على هذا الجهاز", "أدلة المهارات"],
        "de": ["Auf diesem Gerät", "Kompetenznachweise"],
        "es": ["En este dispositivo", "Evidencias de competencias"],
        "hi": ["इस डिवाइस पर", "कौशल के प्रमाण"],
        "id": ["Di perangkat ini", "Bukti keterampilan"],
        "it": ["Su questo dispositivo", "Prove delle competenze"],
        "ja": ["この端末内", "スキルの証跡"],
        "ko": ["이 기기에서", "역량 증빙"],
        "nl": ["Op dit apparaat", "Vaardigheidsbewijzen"],
        "pt": ["Neste dispositivo", "Evidências de competências"],
        "ru": ["На этом устройстве", "Подтверждения навыков"],
        "tr": ["Bu cihazda", "Beceri kanıtları"],
        "vi": ["Trên thiết bị này", "Minh chứng kỹ năng"],
        "zh-Hans": ["此设备上的数据", "技能证明"]
    ]
}
