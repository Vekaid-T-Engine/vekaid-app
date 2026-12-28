import Foundation

/// Timing and ranges from the public 23.50.1 Vek artwork.
struct NativeVekMotion: Equatable {
    let lift, eyeScale, waveDegrees, glow, shadow: Double

    static let resting = Self(lift: 0, eyeScale: 1, waveDegrees: 0, glow: 0.7, shadow: 1)

    /// A more visible, bounded hero animation; existing small mascot poses stay unchanged.
    static func expressive(at seconds: Double) -> Self {
        let p = sample(at: seconds, animated: true)
        return Self(lift: p.lift * 2.8, eyeScale: p.eyeScale, waveDegrees: p.waveDegrees * 1.9,
                    glow: p.glow, shadow: p.shadow)
    }

    static func sample(at seconds: Double, animated: Bool) -> Self {
        guard animated, seconds.isFinite, seconds >= 0 else { return .resting }
        func phase(_ period: Double) -> Double { seconds.truncatingRemainder(dividingBy: period) / period }
        func ease(_ x: Double) -> Double { (1 - cos(.pi * min(1, max(0, x)))) / 2 }
        let bob = (1 - cos(2 * .pi * phase(3.2))) / 2
        let eye = phase(5.3)
        let blink = max(0, 1 - abs(eye - 0.45) / 0.02)
        let arm = phase(8)
        let wave = ease((arm - 0.70) / 0.08) * (1 - ease((arm - 0.90) / 0.10))
        return Self(lift: -5 * bob, eyeScale: 1 - 0.92 * blink, waveDegrees: -25 * wave,
                    glow: 0.7 + 0.3 * bob, shadow: 1 - 0.2 * bob)
    }
}
