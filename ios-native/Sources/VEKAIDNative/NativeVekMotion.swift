import Foundation

/// A short performance starts at the user event, never at an arbitrary wall-clock phase.
struct NativeVekMotion: Equatable {
    enum Mood: CaseIterable { case welcome, idle, attention, searching, encouragement, success, review, complete }
    var lift = 0.0, lean = 0.0, tilt = 0.0, look = 0.0, nod = 0.0
    var wing = 0.0, salute = 0.0, eyeScale = 1.0, smile = 0.0, glint = 0.0
    static let resting = Self()
    static let duration = 2.6

    static func sample(at t: Double, animated: Bool, mood: Mood = .welcome) -> Self {
        guard animated, t.isFinite, t >= 0, t < duration else { return .resting }
        func ease(_ x: Double) -> Double { (1 - cos(.pi * min(1, max(0, x)))) / 2 }
        func arc(_ a: Double, _ b: Double, _ c: Double) -> Double {
            ease((t-a)/(b-a)) - ease((t-b)/(c-b))
        }
        let turn = arc(0.06, 0.54, 2.25)
        let jump = arc(0.26, 0.69, 1.35)
        let tuck = arc(0, 0.25, 0.47) + 0.55 * arc(1.13, 1.38, 1.69)
        let beat = arc(0.18, 0.51, 0.89) + 0.62 * arc(0.9, 1.14, 1.55)
        var pose = Self()
        pose.eyeScale = 1 - 0.94 * arc(1.81, 1.91, 2.04)
        switch mood {
        case .welcome:
            pose.lift = 8 * tuck - 17 * jump
            pose.lean = -6 * jump
            pose.tilt = -13 * turn + 8 * tuck
            pose.look = -4 * arc(0.68, 1.1, 1.74)
            pose.wing = 39 * beat
            pose.salute = 79 * arc(0.75, 1.08, 1.74) + 36 * arc(1.36, 1.55, 1.9)
            pose.glint = arc(0.28, 0.75, 1.28)
        case .attention, .searching:
            let glance = mood == .searching ? arc(0.75, 1.18, 1.88) : 0
            pose.look = -5 * turn + 8 * glance
            pose.lean = -8 * turn + 12 * glance
            pose.tilt = -18 * turn + 29 * glance
            pose.nod = 6 * arc(0.22, 0.82, 1.76)
            pose.salute = -52 * turn
        case .encouragement, .review:
            pose.tilt = 16 * turn
            pose.look = -3 * turn
            pose.nod = 8 * (arc(0.15, 0.51, 0.83) + arc(0.85, 1.12, 1.5))
            pose.salute = -42 * arc(0.45, 0.95, 1.6)
            pose.smile = mood == .encouragement ? jump : 0
        case .success, .complete:
            pose.lift = 9 * tuck - 20 * jump
            pose.wing = 88 * beat
            pose.smile = arc(0.19, 0.5, 1.5)
            pose.glint = arc(0.3, 0.81, 1.6)
            pose.tilt = (mood == .complete ? 14 : -9) * jump
        case .idle:
            pose.lift = -3 * turn
            pose.look = -2 * arc(0.3, 1.3, 2.12)
        }
        return pose
    }
}
