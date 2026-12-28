import SwiftUI

/// The timeline exists only for a gesture. Idle pauses use a cancellable sleep, not a render loop.
struct NativeVekCompanion: View {
    let mood: NativeVekMotion.Mood
    var size: CGFloat = 56
    var active = true
    var repeats = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.vekaidReduceMotion) private var appReduced
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @State private var visible = true
    @State private var start: Date?
    @State private var action: NativeVekMotion.Mood = .idle

    private var moving: Bool {
        active && visible && phase == .active && !reduced && !appReduced && !opaque && contrast != .increased && !appContrast
    }

    var body: some View {
        if #available(iOS 18, *) {
            character.onScrollVisibilityChange(threshold: 0.1) { visible = $0 }
        } else {
            character
        }
    }

    private var character: some View {
        Group {
            if moving, let start {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { tick in
                    drawing(.sample(at: tick.date.timeIntervalSince(start), animated: true, mood: action))
                }
            } else {
                drawing(.resting)
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: moving ? mood : nil) {
            start = nil
            guard moving else { return }
            var gesture = mood
            repeat {
                guard !Task.isCancelled else { return }
                action = gesture
                start = Date()
                do { try await Task.sleep(nanoseconds: UInt64(NativeVekMotion.duration * 1e9)) }
                catch { return }
                start = nil
                guard #available(iOS 18, *), repeats else { return }
                gesture = .idle
                do { try await Task.sleep(nanoseconds: 5_000_000_000) }
                catch { return }
            } while !Task.isCancelled
        }
    }

    private func drawing(_ pose: NativeVekMotion) -> some View {
        Canvas { context, bounds in
            context.scaleBy(x: bounds.width / 200, y: bounds.height / 200)
            for plate in NativeVekArt(pose).plates {
                var path = Path()
                path.move(to: plate.start)
                for curve in plate.curves { path.addQuadCurve(to: curve.end, control: curve.control) }
                path.closeSubpath()
                let rect = path.boundingRect
                let colors: [Color]
                switch plate.finish {
                case .silver: colors = [.white, VEKAIDTheme.Palette.silver.color, VEKAIDTheme.selectedFill, VEKAIDTheme.paper]
                case .edge: colors = [.white, VEKAIDTheme.Palette.silver.color]
                case .graphite: colors = [VEKAIDTheme.selectedFill, VEKAIDTheme.onPaper]
                case .enamel: colors = [VEKAIDTheme.onPaper, VEKAIDTheme.Palette.surface.color, VEKAIDTheme.selectedFill]
                case .ice: colors = [.white, VEKAIDTheme.paper, VEKAIDTheme.Palette.silver.color]
                case .pupil: colors = [.black, VEKAIDTheme.onPaper]
                case .light: colors = [.white]
                case .shadow: colors = [.black.opacity(0.35)]
                }
                context.fill(path, with: .linearGradient(Gradient(colors: colors),
                    startPoint: CGPoint(x: rect.minX, y: rect.minY),
                    endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
            }
        }
    }
}
