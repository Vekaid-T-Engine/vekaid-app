import SwiftUI

/// The timeline exists only for a gesture. Idle pauses use a cancellable sleep, not a render loop.
struct NativeVekCompanion: View {
    let mood: NativeVekMotion.Mood
    var size: CGFloat = 56
    var active = true
    var repeats = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.vekaidOpticsActive) private var tabActive
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.vekaidReduceMotion) private var appReduced
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @State private var visible = true
    @State private var start: Date?
    @State private var action: NativeVekMotion.Mood = .idle

    private var moving: Bool {
        active && tabActive && visible && phase == .active && !reduced && !appReduced && !opaque && contrast != .increased && !appContrast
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
        // A sculptural V, not an animal or a face. Keep the existing mood and
        // visibility lifecycle so the emblem responds only to real UI events.
        ZStack {
            ForEach(0..<7, id: \.self) { index in
                let depth = CGFloat(6 - index)
                let spread = 0.032 + CGFloat(pose.glint) * 0.010
                VEKAIDMark()
                    .stroke(
                        index == 6 ? VEKAIDMark.silver : LinearGradient(
                            colors: [VEKAIDTheme.Palette.silver.color.opacity(0.48),
                                     VEKAIDTheme.Palette.titaniumDeep.color.opacity(0.22),
                                     VEKAIDTheme.Palette.softWhite.color.opacity(0.68)],
                            startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: size * 0.085, lineCap: .round, lineJoin: .round))
                    .frame(width: size * 0.74, height: size * 0.74)
                    .offset(x: -depth * size * spread, y: depth * size * 0.016)
                    .opacity(index == 6 ? 1 : Double(index + 1) * 0.10)
            }
        }
        .rotationEffect(.degrees(pose.tilt * 0.22))
        .scaleEffect(CGFloat(1 + pose.glint * 0.06))
        .offset(x: CGFloat(pose.lean) * size / 420, y: CGFloat(pose.lift) * size / 420)
    }
}
