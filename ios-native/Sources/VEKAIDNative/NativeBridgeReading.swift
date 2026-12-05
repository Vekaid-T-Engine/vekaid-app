import Foundation

/// State for the private bridge only. Imported files are never used as live data.
struct NativeBridgeReading {
    private(set) var current: NativeLocalLiveReport?
    private(set) var requiresNewInvitation = false

    mutating func receive(_ data: Data, now: Date = .now) throws {
        guard !requiresNewInvitation else { throw NativeLocalLiveReport.Failure.invalid }
        current = try NativeLocalLiveReport.decode(data, now: now, previous: current)
    }

    mutating func reset() { self = Self() }

    mutating func invalidateCredential() {
        current = nil
        requiresNewInvitation = true
    }
}

/// Polling stays slow on unavailable PCs and never counts a cancelled request.
struct NativeBridgeRetry {
    private(set) var failures = 0

    mutating func failed() { failures = min(failures + 1, 3) }
    mutating func recovered() { failures = 0 }
    var delayNanoseconds: UInt64 { UInt64(15 * (1 << min(failures, 2))) * 1_000_000_000 }
}
