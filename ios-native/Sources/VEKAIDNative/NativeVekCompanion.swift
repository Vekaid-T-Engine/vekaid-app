import SwiftUI

/// A native Canvas translation of VEKAID's public Vek vector, not a WebView or agent status.
struct NativeVekCompanion: View {
    var standalone = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Group {
            if standalone {
                animatedDrawing
            } else {
                VEKAIDPanel(.quiet) {
                    HStack(spacing: 10) {
                        animatedDrawing.frame(width: 116, height: 110)
                        Text(verbatim: "Vek").font(.headline.weight(.semibold))
                    }
                    .foregroundStyle(VEKAIDTheme.ink)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var animatedDrawing: some View {
        Group {
            if scenePhase == .active && !systemReduceMotion && !appReduceMotion
                && !highContrast && !reduceTransparency {
                TimelineView(.animation(minimumInterval: 1.0 / 24)) { now in
                    drawing(.sample(at: now.date.timeIntervalSinceReferenceDate, animated: true))
                }
            } else {
                drawing(.resting)
            }
        }
    }

    private func drawing(_ pose: NativeVekMotion) -> some View {
        Canvas { base, size in
            var art = base
            art.scaleBy(x: size.width / 180, y: size.height / 170)
            let shadowWidth = 70 * CGFloat(pose.shadow)
            art.fill(Path(ellipseIn: CGRect(x: 90 - shadowWidth / 2, y: 150, width: shadowWidth, height: 10)),
                     with: .color(.white.opacity(0.30)))
            art.translateBy(x: 0, y: CGFloat(pose.lift))
            let metal = GraphicsContext.Shading.linearGradient(
                Gradient(stops: [.init(color: .white, location: 0),
                                 .init(color: Color(white: 0.70), location: 0.45),
                                 .init(color: Color(white: 0.31), location: 1)]),
                startPoint: CGPoint(x: 35, y: 36), endPoint: CGPoint(x: 148, y: 140))
            var arm = art
            arm.translateBy(x: 128, y: 102)
            arm.rotate(by: .degrees(pose.waveDegrees))
            arm.translateBy(x: -128, y: -102)
            paint(shape(124, 98) {
                $0.addQuadCurve(to: CGPoint(x: 150, y: 113), control: CGPoint(x: 148, y: 93))
                $0.addQuadCurve(to: CGPoint(x: 136, y: 120), control: CGPoint(x: 149, y: 124))
                $0.addLine(to: CGPoint(x: 120, y: 113)); $0.closeSubpath()
            }, on: arm, metal: metal)
            paint(shape(57, 99) {
                $0.addQuadCurve(to: CGPoint(x: 35, y: 113), control: CGPoint(x: 37, y: 93))
                $0.addQuadCurve(to: CGPoint(x: 50, y: 120), control: CGPoint(x: 37, y: 125))
                $0.addLine(to: CGPoint(x: 61, y: 113)); $0.closeSubpath()
            }, on: art, metal: metal)
            paint(shape(62, 91) {
                $0.addQuadCurve(to: CGPoint(x: 118, y: 91), control: CGPoint(x: 90, y: 82))
                $0.addLine(to: CGPoint(x: 121, y: 117))
                $0.addQuadCurve(to: CGPoint(x: 90, y: 145), control: CGPoint(x: 118, y: 137))
                $0.addQuadCurve(to: CGPoint(x: 59, y: 117), control: CGPoint(x: 62, y: 137))
                $0.closeSubpath()
            }, on: art, metal: metal)
            art.stroke(shape(79, 108) {
                $0.addLine(to: CGPoint(x: 90, y: 128)); $0.addLine(to: CGPoint(x: 101, y: 108))
            }, with: .color(.white.opacity(pose.glow)), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            art.stroke(shape(95, 31) {
                $0.addQuadCurve(to: CGPoint(x: 113, y: 18), control: CGPoint(x: 95, y: 13))
            }, with: .color(Color(white: 0.68)), lineWidth: 3)
            art.fill(Path(ellipseIn: CGRect(x: 109, y: 12, width: 12, height: 12)),
                     with: .color(.white.opacity(pose.glow)))
            paint(Path(roundedRect: CGRect(x: 34, y: 35, width: 112, height: 70), cornerRadius: 31),
                  on: art, metal: metal)
            let visor = Path(roundedRect: CGRect(x: 43, y: 43, width: 94, height: 54), cornerRadius: 24)
            art.fill(visor, with: .radialGradient(Gradient(colors: [Color(white: 0.19), Color(white: 0.06)]),
                                                 center: CGPoint(x: 90, y: 69), startRadius: 0, endRadius: 48))
            art.stroke(visor, with: .color(Color(white: 0.38)), lineWidth: 1)
            for x: CGFloat in [63, 107] {
                let height = CGFloat(18 * pose.eyeScale)
                art.fill(Path(roundedRect: CGRect(x: x, y: 69 - height / 2, width: 10, height: height),
                              cornerRadius: min(5, height / 2)), with: .color(.white))
            }
            art.stroke(shape(84, 84) {
                $0.addQuadCurve(to: CGPoint(x: 96, y: 84), control: CGPoint(x: 90, y: 88))
            }, with: .color(Color(white: 0.82)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            for x: CGFloat in [28, 145] {
                art.fill(Path(roundedRect: CGRect(x: x, y: 57, width: 7, height: 23), cornerRadius: 3),
                         with: .color(Color(white: 0.56)))
            }
        }
        .allowsHitTesting(false)
    }

    private func paint(_ path: Path, on context: GraphicsContext, metal: GraphicsContext.Shading) {
        context.fill(path, with: metal)
        context.stroke(path, with: .color(Color(white: 0.84)), lineWidth: 1)
    }

    private func shape(_ x: CGFloat, _ y: CGFloat, points: (inout Path) -> Void) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: x, y: y))
        points(&path)
        return path
    }
}
