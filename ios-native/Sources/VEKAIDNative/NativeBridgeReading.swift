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
