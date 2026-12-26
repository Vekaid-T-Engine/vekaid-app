import Combine
import Foundation
import MetricKit

/// Counts from the last delivered crash-diagnostic batch, not a crash-free-rate estimate.
/// No payload, identifier, exception text or user activity is retained or transmitted.
struct NativeCrashSummary: Codable, Equatable {
    let crashReportCount: Int
    let receivedAt: Date

    static func make(counts: [Int], receivedAt: Date) -> Self? {
        guard !counts.isEmpty, receivedAt.timeIntervalSince1970.isFinite else { return nil }
        var total = 0
        for count in counts {
            guard count >= 0 else { return nil }
            let (next, overflow) = total.addingReportingOverflow(count)
            guard !overflow else { return nil }
            total = next
        }
        guard total > 0 else { return nil }
        return Self(crashReportCount: total, receivedAt: receivedAt)
    }

    static func decode(_ data: Data?) -> Self? {
        guard let data, let value = try? JSONDecoder().decode(Self.self, from: data),
              value.crashReportCount > 0, value.receivedAt.timeIntervalSince1970.isFinite else { return nil }
        return value
    }

    /// User-initiated export of the existing aggregate only. The day is the receipt
    /// day (UTC), not the crash day; no stack, identity, device, account or app version.
    var shareReport: String? {
        guard crashReportCount > 0, receivedAt.timeIntervalSince1970.isFinite else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return [
            "VEKAID diagnostic summary v1",
            "reports_in_last_received_crash_batch: \(crashReportCount)",
            "receipt_day_utc: \(formatter.string(from: receivedAt))"
        ].joined(separator: "\n")
    }

    func canReplace(_ existing: Self?) -> Bool {
        existing.map { receivedAt >= $0.receivedAt } ?? true
    }
}

@MainActor
public final class NativeReleaseDiagnostics: NSObject, ObservableObject, MXMetricManagerSubscriber {
    public static let shared = NativeReleaseDiagnostics()
    private static let key = "vekaid.native.releaseCrashSummary.v1"
    @Published private(set) var summary: NativeCrashSummary?
    private var started = false

    private override init() {
        summary = NativeCrashSummary.decode(UserDefaults.standard.data(forKey: Self.key))
        super.init()
    }

    public func start() {
        guard !started else { return }
        started = true
        MXMetricManager.shared.add(self)
    }

    nonisolated public func didReceive(_ payloads: [MXDiagnosticPayload]) {
        let counts = payloads.map { $0.crashDiagnostics?.count ?? 0 }
        guard let result = NativeCrashSummary.make(counts: counts, receivedAt: .now) else { return }
        Task { @MainActor [weak self] in
            // Main-actor tasks may arrive out of order; keep the most recently received batch.
            guard let self, result.canReplace(self.summary),
                  let data = try? JSONEncoder().encode(result) else { return }
            UserDefaults.standard.set(data, forKey: Self.key)
            self.summary = result
        }
    }
}
