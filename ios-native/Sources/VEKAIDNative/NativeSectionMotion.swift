import Foundation

/// Native tab entrance: readable at its start, spatial continuity without recreating navigation stacks.
struct NativeSectionMotion: Equatable {
    static let durationMS: UInt64 = 340
    static let duration = Double(durationMS) / 1_000

    var opacity: Double
    var offsetY: Double
    var scale: Double

    static let resting = Self(opacity: 1, offsetY: 0, scale: 1)

    static func sample(elapsed: Double, reduceMotion: Bool, increasedContrast: Bool = false) -> Self {
        guard !reduceMotion, elapsed.isFinite, elapsed < duration else { return .resting }
        let progress = max(0, elapsed / duration)
        let remaining = 1 - timingCurve(progress)
        return Self(
            opacity: increasedContrast ? 1 : 1 - 0.36 * remaining,
            offsetY: 22 * remaining,
            scale: 1 - 0.025 * remaining
        )
    }

    private static func timingCurve(_ progress: Double) -> Double {
        guard progress > 0 else { return 0 }
        // CSS cubic-bezier(.2, .82, .2, 1): invert x(t) to get output y(t).
        func cubic(_ t: Double, _ a: Double, _ b: Double) -> Double {
            let r = 1 - t
            return 3 * r * r * t * a + 3 * r * t * t * b + t * t * t
        }
        var lo = 0.0, hi = 1.0
        for _ in 0..<18 {
            let mid = (lo + hi) / 2
            if cubic(mid, 0.2, 0.2) < progress { lo = mid } else { hi = mid }
        }
        return cubic((lo + hi) / 2, 0.82, 1)
    }
}
