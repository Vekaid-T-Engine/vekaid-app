import SwiftUI

struct LaunchIdent: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    @Environment(\.scenePhase) private var scenePhase
    @State private var anchor = Date()
    @ScaledMetric(relativeTo: .title3) private var identSize = 196.0

    var body: some View {
        let reduced = systemReduceMotion || appReduceMotion
        let moving = !reduced && scenePhase == .active
        ZStack {
            VEKAIDAtmosphere()
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !moving)) { context in
                let motion = NativeLaunchMotion(seconds: context.date.timeIntervalSince(anchor),
                                                reduceMotion: reduced, active: moving)
                stage(motion)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func stage(_ motion: NativeLaunchMotion) -> some View {
        let side = min(identSize, 236)
        let effects = !highContrast && !reduceTransparency
        return VStack(spacing: 18) {
            ZStack {
                if effects {
                    Circle()
                        .fill(RadialGradient(colors: [.white, .clear], center: .center,
                                             startRadius: 4, endRadius: side * 0.42))
                        .frame(width: side * 0.84, height: side * 0.84)
                        .opacity(motion.haloOpacity)
                }
                ForEach([0.19, 0.32], id: \.self) { delay in
                    let ring = motion.ring(delay: delay)
                    Circle()
                        .strokeBorder(.white, lineWidth: 1)
                        .frame(width: side * 0.70, height: side * 0.70)
                        .scaleEffect(ring.scale)
                        .opacity(ring.opacity)
                }
                Circle()
                    .trim(from: 0, to: 0.15)
                    .stroke(.white, style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
                    .frame(width: side * 0.78, height: side * 0.78)
                    .rotationEffect(.degrees(motion.sweepAngle))
                    .opacity(motion.sweepOpacity)
                VEKAIDMark()
                    .trim(from: 0, to: motion.markReveal)
                    .stroke(highContrast ? AnyShapeStyle(Color.white) : AnyShapeStyle(VEKAIDMark.silver),
                            style: StrokeStyle(lineWidth: side * 0.72 * 18 / 160,
                                               lineCap: .round, lineJoin: .round))
                    .frame(width: side * 0.72, height: side * 0.72)
                    .scaleEffect(motion.markScale)
            }
            .frame(width: side, height: side)
            Text(verbatim: "VEKAID")
                .font(.headline.weight(.semibold))
                .tracking(6)
                .foregroundStyle(VEKAIDTheme.ink)
                .opacity(motion.brandOpacity)
                .offset(y: motion.brandOffset)
        }
    }
}
