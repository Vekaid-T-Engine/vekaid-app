import Foundation

struct NativeManualAvailability: Equatable, Sendable {
    enum Service: String, CaseIterable, Sendable {
        case codex, chatgpt, claudeCode = "claude-code", claudeChat = "claude-chat"
        case deepseekChat = "deepseek-chat", deepseekAPI = "deepseek-api", ollama
        var title: String {
            switch self {
            case .codex: return "OpenAI Codex"
            case .chatgpt: return "ChatGPT"
            case .claudeCode: return "Claude Code"
            case .claudeChat: return "Claude Chat"
            case .deepseekChat: return "DeepSeek Chat"
            case .deepseekAPI: return "DeepSeek API"
            case .ollama: return "Ollama · Qwen3.5"
            }
        }
    }

    enum Status: String, Sendable { case unknown, available, cooldown, unavailable }
    enum Rejection: Error { case invalid, notNewer }
    struct Observation: Equatable, Identifiable, Sendable {
        let id: Service
        let state: Status
        let observedAt: Date?
        let resetLocal: String?
        let note: String
    }

    static let maxBytes = 32_000
    let exportedAt: Date
    let observations: [Observation]

    static func decode(_ data: Data, previous: Date? = nil) throws -> Self {
        guard data.count <= maxBytes,
              let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              root["schema"] as? String == "vekaid.cooldowns.manual.v1",
              let date = timestamp(root["exported_at"]),
              let rows = root["observations"] as? [[String: Any]],
              rows.count == Service.allCases.count else { throw Rejection.invalid }
        var values = [Service: Observation]()
        for row in rows {
            guard let id = (row["id"] as? String).flatMap(Service.init), values[id] == nil,
                  let state = (row["state"] as? String).flatMap(Status.init),
                  let note = row["note"] as? String, note.utf16.count <= 180,
                  let reset = row["reset"] as? String,
                  reset.isEmpty || validLocal(reset) else { throw Rejection.invalid }
            let at = timestamp(row["observed_at"])
            guard (at.map { $0 <= date } ?? (row["observed_at"] is NSNull && state == .unknown)) else {
                throw Rejection.invalid
            }
            values[id] = Observation(id: id, state: state, observedAt: at,
                                     resetLocal: reset.isEmpty ? nil : reset, note: note)
        }
        // Every export is historical; a local reset has no zone and never changes status.
        if let previous, date <= previous { throw Rejection.notNewer }
        return Self(exportedAt: date, observations: Service.allCases.compactMap { values[$0] })
    }

    private static func timestamp(_ value: Any?) -> Date? {
        guard let value = value as? String, value.utf8.count <= 30, value.hasSuffix("Z") else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: value) ?? ISO8601DateFormatter().date(from: value)
    }

    private static func validLocal(_ value: String) -> Bool {
        guard value.utf8.count == 16,
              value.range(of: #"^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}$"#,
                          options: .regularExpression) != nil else { return false }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        guard let date = formatter.date(from: value) else { return false }
        return formatter.string(from: date) == value
    }
}

/// Dedicated on-device store; imported files are never modified.
struct NativeManualAvailabilityStore: Sendable {
    let path: URL

    static func local() throws -> Self {
        var folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
            .appendingPathComponent("VEKAID-Local", isDirectory: true)
            .appendingPathComponent("ManualAvailability", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        #if os(iOS)
        var policy = URLResourceValues()
        policy.isExcludedFromBackup = true
        try folder.setResourceValues(policy)
        #endif
        return Self(path: folder.appendingPathComponent("observations-v1.json"))
    }

    func read() throws -> NativeManualAvailability? {
        do {
            return try NativeManualAvailability.decode(
                NativeLocalLiveReportStore.readBounded(path, maxBytes: NativeManualAvailability.maxBytes))
        } catch let error as CocoaError where [.fileNoSuchFile, .fileReadNoSuchFile].contains(error.code) {
            return nil
        }
    }

    func apply(_ report: NativeManualAvailability, now: Date = .now) throws {
        if let prior = try read(), report.exportedAt <= prior.exportedAt {
            throw NativeManualAvailability.Rejection.notNewer
        }
        guard report.exportedAt <= now.addingTimeInterval(300) else {
            throw NativeManualAvailability.Rejection.invalid
        }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let rows: [[String: Any]] = report.observations.map { row in
            ["id": row.id.rawValue, "state": row.state.rawValue,
             "observed_at": row.observedAt.map { formatter.string(from: $0) as Any } ?? NSNull(),
             "reset": row.resetLocal ?? "", "note": row.note]
        }
        let data = try JSONSerialization.data(withJSONObject: [
            "schema": "vekaid.cooldowns.manual.v1", "exported_at": formatter.string(from: report.exportedAt),
            "observations": rows
        ], options: [.sortedKeys])
        _ = try NativeManualAvailability.decode(data)
        #if os(iOS)
        try data.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: path, options: [.atomic])
        #endif
    }

    func clear() throws {
        do { try FileManager.default.removeItem(at: path) }
        catch let error as CocoaError where [.fileNoSuchFile, .fileReadNoSuchFile].contains(error.code) {}
    }
}
