import Foundation

/// A report is an observation only. It never grants access to the private bridge.
struct NativeLocalLiveReport: Codable, Equatable, Sendable {
    enum Failure: Error { case invalid, oversized, older }
    enum ProviderID: String, Codable, CaseIterable, Sendable {
        case claude, codex, images = "chatgpt-images", ollama, wangp
        var title: String {
            switch self {
            case .claude: "Claude Code"
            case .codex: "Codex"
            case .images: "ChatGPT Images"
            case .ollama: "Ollama"
            case .wangp: "WanGP"
            }
        }
    }
    enum ProviderState: String, Codable, Sendable {
        case unknown, present = "process-present", absent = "process-absent", limited, available, busy
    }
    struct Provider: Codable, Equatable, Sendable {
        let id: ProviderID
        let state: ProviderState
        let used_percent: Double?
        let reset_at: String?
    }
    static let maxBytes = 65_536
    static let metrics = ["cpu_percent", "ram_percent", "gpu_percent", "gpu_temperature_c", "vram_percent", "storage_percent"]
    let format: String
    let observed_at: String
    let providers: [Provider]
    let hardware: [String: Double]

    static func parseDate(_ text: String) -> Date? {
        guard text.utf8.count <= 40 else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: text) ?? ISO8601DateFormatter().date(from: text)
    }

    var observedAt: Date? { Self.parseDate(observed_at) }
    func isStale(at now: Date) -> Bool { observedAt.map { now.timeIntervalSince($0) >= 120 } ?? true }

    static func decode(_ data: Data, now: Date = .now, previous: Self? = nil) throws -> Self {
        guard !data.isEmpty, data.count <= maxBytes else { throw Failure.oversized }
        struct ReportInput: Decodable {
            let format: String
            let observed_at: String
            let providers: [Provider]
            let hardware: [String: Double]?
        }
        let raw = try JSONDecoder().decode(ReportInput.self, from: data)
        let hardware = raw.hardware ?? [:]
        guard raw.format == "vekaid.live.v1", let observed = parseDate(raw.observed_at), observed <= now.addingTimeInterval(60),
              raw.providers.count <= ProviderID.allCases.count,
              Set(raw.providers.map(\.id)).count == raw.providers.count,
              raw.providers.allSatisfy({ row in
                  row.used_percent.map { $0.isFinite && (0...100).contains($0) } ?? true
              })
        else { throw Failure.invalid }
        if let prior = previous?.observedAt, observed < prior { throw Failure.older }
        let providers = raw.providers.map { row in
            Provider(id: row.id, state: row.state, used_percent: row.used_percent,
                     reset_at: row.reset_at.flatMap { parseDate($0) == nil ? nil : $0 })
        }
        var values: [String: Double] = [:]
        for metric in metrics {
            let maximum = metric == "gpu_temperature_c" ? 150.0 : 100.0
            if let value = hardware[metric], value.isFinite, (0...maximum).contains(value) {
                values[metric] = value
            }
        }
        for (key, part, total, invert) in [
            ("vram_percent","vram_used_mib","vram_total_mib",false),
            ("storage_percent","storage_free_bytes","storage_total_bytes",true)
        ] {
            if let a = hardware[part], let b = hardware[total],
               b.isFinite, b > 0, b <= 9_007_199_254_740_991, (0...b).contains(a) {
                values[key] = (1000 * (invert ? 1 - a / b : a / b)).rounded() / 10
            }
        }
        return Self(format: raw.format, observed_at: raw.observed_at, providers: providers, hardware: values)
    }
}

struct NativeLocalLiveReportStore {
    let path: URL

    static func appStore() throws -> Self {
        var folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
            .appendingPathComponent("VEKAID-Local", isDirectory: true)
            .appendingPathComponent("LiveReports", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        #if os(iOS)
        var policy = URLResourceValues()
        policy.isExcludedFromBackup = true
        try folder.setResourceValues(policy)
        #endif
        return Self(path: folder.appendingPathComponent("live-report-v1.json"))
    }

    static func readBounded(_ url: URL, maxBytes: Int = NativeLocalLiveReport.maxBytes) throws -> Data {
        guard url.isFileURL, (1...120_000).contains(maxBytes) else { throw NativeLocalLiveReport.Failure.invalid }
        let attr = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey])
        guard attr.isRegularFile == true, attr.isSymbolicLink != true else { throw NativeLocalLiveReport.Failure.invalid }
        guard let size = attr.fileSize, (1...maxBytes).contains(size) else {
            throw NativeLocalLiveReport.Failure.oversized
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var data = Data()
        while data.count <= maxBytes {
            let cap = maxBytes + 1 - data.count
            guard let chunk = try handle.read(upToCount: cap), !chunk.isEmpty else { return data }
            data.append(chunk)
        }
        throw NativeLocalLiveReport.Failure.oversized
    }

    func load(now: Date = .now) throws -> NativeLocalLiveReport? {
        do { return try NativeLocalLiveReport.decode(Self.readBounded(path), now: now) }
        catch let e as CocoaError where e.code == .fileReadNoSuchFile || e.code == .fileNoSuchFile { return nil }
    }

    func apply(_ report: NativeLocalLiveReport, now: Date = .now) throws -> NativeLocalLiveReport {
        let sanitized = try NativeLocalLiveReport.decode(JSONEncoder().encode(report), now: now, previous: load(now: now))
        let data = try JSONEncoder().encode(sanitized)
        #if os(iOS)
        try data.write(to: path, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: path, options: [.atomic])
        #endif
        return sanitized
    }

    func clear() throws {
        do { try FileManager.default.removeItem(at: path) }
        catch let e as CocoaError where e.code == .fileReadNoSuchFile || e.code == .fileNoSuchFile { }
    }
}
