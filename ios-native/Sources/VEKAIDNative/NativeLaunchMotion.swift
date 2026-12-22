import Foundation

/// Deterministic native timing for the Web's V settle, rings, sweep, halo and wordmark.
struct NativeLaunchMotion {
    struct Ring {
        let scale: Double
        let opacity: Double
    }

    static let durationMS: UInt64 = 1_160
    let seconds: Double
    let active: Bool

    init(seconds: Double, reduceMotion: Bool, active: Bool) {
        self.seconds = seconds.isFinite ? max(0, seconds) : 0
        self.active = active && !reduceMotion
    }

    /// The original Web ident draws the existing mark after 120 ms, over 750 ms.
    var markReveal: Double { active ? ease(phase(0.12, 0.75)) : 1 }

    static func shouldReplay(afterBackground duration: TimeInterval, reduceMotion: Bool) -> Bool {
        !reduceMotion && duration.isFinite && duration > 1.5
    }

    var markScale: Double {
        guard active else { return 1 }
        if seconds < 0.54 { return 0.94 + ease(phase(0.06, 0.48)) * 0.08 }
        return 1.02 - ease(phase(0.54, 0.30)) * 0.02
    }

    var brandOpacity: Double { active ? ease(phase(0.53, 0.39)) : 1 }
    var brandOffset: Double { 8 * (1 - brandOpacity) }
    var haloOpacity: Double {
        guard active else { return 0 }
        let p = phase(0.25, 0.72)
        return sin(.pi * p) * 0.19
    }
    var sweepOpacity: Double {
        guard active else { return 0 }
        return min(ease(phase(0.28, 0.25)), 1 - ease(phase(0.91, 0.22))) * 0.68
    }
    var sweepAngle: Double { -35 + ease(phase(0.28, 0.79)) * 360 }

    func ring(delay: Double) -> Ring {
        guard active else { return Ring(scale: 1, opacity: 0) }
        let p = phase(delay, 0.78)
        let opacity = p < 0.36 ? p / 0.36 : (1 - p) / 0.64
        return Ring(scale: 0.70 + ease(p) * 0.68, opacity: opacity * 0.46)
    }

    private func phase(_ delay: Double, _ duration: Double) -> Double {
        min(1, max(0, (seconds - delay) / duration))
    }

    private func ease(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
}
