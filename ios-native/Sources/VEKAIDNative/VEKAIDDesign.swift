import Foundation
import SwiftUI

private struct VEKAIDReduceMotionKey: EnvironmentKey {
    static let defaultValue = false
}

private struct VEKAIDLargerTouchTargetsKey: EnvironmentKey {
    static let defaultValue = false
}

private struct VEKAIDIncreasedContrastKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var vekaidLargerTouchTargets: Bool {
        get { self[VEKAIDLargerTouchTargetsKey.self] }
        set { self[VEKAIDLargerTouchTargetsKey.self] = newValue }
    }

    var vekaidIncreasedContrast: Bool {
        get { self[VEKAIDIncreasedContrastKey.self] }
        set { self[VEKAIDIncreasedContrastKey.self] = newValue }
    }

    var vekaidReduceMotion: Bool {
        get { self[VEKAIDReduceMotionKey.self] }
        set { self[VEKAIDReduceMotionKey.self] = newValue }
    }
}

enum VEKAIDTheme {
    static let pageInset: CGFloat = 18
    static let sectionGap: CGFloat = 26
    static let cardInset: CGFloat = 16
    static let corner: CGFloat = 20

    // Role colors derived from the effective dark web surface, not older tinted variants.
    static let backdrop = Color(red: 5 / 255, green: 5 / 255, blue: 5 / 255)
    static let ink = Color(white: 0.98)
    static let muted = Color(white: 0.78)   // 0.72 failed the automated contrast audit (9 Dec)
    static let paper = Color(white: 0.94)
    static let onPaper = Color(white: 0.07)
}

struct VEKAIDAtmosphere: View {
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                VEKAIDTheme.backdrop
                if !highContrast && !reduceTransparency {
                    Image("Atmosphere", bundle: .module)
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
                        .clipped()
                        .opacity(0.65)
                    LinearGradient(
                        // Darker at the top, where the hero title and value line sit (contrast audit, 9 Dec).
                        colors: [.black.opacity(0.42), .black.opacity(0.78), .black.opacity(0.96)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Two surface levels, so a screen has one clear first thing (refinement lot 1, 8 December 2026).
/// `raised`: the brushed graphite card with depth, for the single primary block of a screen.
/// `quiet`: the same corner and hairline on a flat, darker fill, with no gradient or shadow, for
/// supporting blocks. With Increase Contrast or Reduce Transparency both become solid and outlined.
enum VEKAIDPanelTier: Equatable { case raised, quiet }

struct VEKAIDPanel<Content: View>: View {
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private let tier: VEKAIDPanelTier
    private let content: Content

    init(_ tier: VEKAIDPanelTier = .raised, @ViewBuilder content: () -> Content) {
        self.tier = tier
        self.content = content()
    }

    var body: some View {
        let solid = highContrast || reduceTransparency
        let shape = RoundedRectangle(cornerRadius: VEKAIDTheme.corner, style: .continuous)
        content
            .foregroundStyle(VEKAIDTheme.ink)
            .padding(VEKAIDTheme.cardInset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if tier == .raised {
                    shape.fill(
                        LinearGradient(
                            colors: [Color(white: 0.115).opacity(solid ? 1 : 0.94),
                                     Color(white: 0.047).opacity(solid ? 1 : 0.88)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .black.opacity(solid ? 0 : 0.4), radius: 16, y: 8)
                } else {
                    shape.fill(Color(white: solid ? 0.09 : 0.055).opacity(solid ? 1 : 0.82))
                }
            }
            .overlay {
                shape.strokeBorder(Color.white.opacity(solid ? 0.54 : (tier == .raised ? 0.18 : 0.09)), lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

struct VEKAIDActionStyle: ButtonStyle {
    enum Emphasis: Equatable { case primary, secondary }
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    @Environment(\.vekaidLargerTouchTargets) private var enlarged
    let emphasis: Emphasis

    func makeBody(configuration: Configuration) -> some View {
        let primary = emphasis == .primary
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(primary ? VEKAIDTheme.onPaper : VEKAIDTheme.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(minWidth: 48, minHeight: 48)
            .frame(minWidth: enlarged ? NativeTouchTargets.minimum(48, enlarged: true) : nil,
                   minHeight: enlarged ? NativeTouchTargets.minimum(48, enlarged: true) : nil)
            .background(shape.fill(primary ? VEKAIDTheme.paper : Color(white: 0.11)))
            .overlay {
                shape.strokeBorder(Color.white.opacity(highContrast ? 0.72 : 0.22))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .contentShape(shape)
            .opacity(isEnabled ? (configuration.isPressed ? 0.86 : 1) : 0.68)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

/// Shared historical V geometry for the launch screen, icon and in-app radar.
struct VEKAIDMark: Shape {
    static let silver = LinearGradient(stops: [
        .init(color: Color(white: 0.97), location: 0),
        .init(color: Color(white: 0.84), location: 0.29),
        .init(color: Color(white: 0.62), location: 0.49),
        .init(color: Color(white: 0.89), location: 0.65),
        .init(color: Color(white: 0.95), location: 0.84),
        .init(color: Color(white: 0.53), location: 1)
    ], startPoint: UnitPoint(x: 0.42, y: 0.17), endPoint: UnitPoint(x: 0.59, y: 0.86))

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let x = rect.midX - side / 2
        let y = rect.midY - side / 2
        return Path { path in
            path.move(to: CGPoint(x: x + side * 34 / 160, y: y + side * 34 / 160))
            path.addLine(to: CGPoint(x: x + side * 80 / 160, y: y + side * 128 / 160))
            path.addLine(to: CGPoint(x: x + side * 126 / 160, y: y + side * 34 / 160))
        }
    }
}

/// Decorative only. A scan animation is not evidence of hardware or agent status.
struct VEKAIDOrbit: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    var sweep: Double = 0

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let stroke = highContrast ? 0.32 : 0.18
            let phase = reduceMotion ? 0.0 : min(1.0, max(0.0, sweep))
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [.white.opacity(0.10), .clear],
                                         center: .center, startRadius: 0, endRadius: side * 0.5))
                    .frame(width: side, height: side)
                ForEach([0.48, 0.66, 0.84, 0.98], id: \.self) { ring in
                    Circle()
                        .strokeBorder(.white.opacity(stroke), lineWidth: 1)
                        .frame(width: side * CGFloat(ring), height: side * CGFloat(ring))
                }
                Circle()
                    .trim(from: 0, to: 0.17)
                    .stroke(.white.opacity(0.60), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                    .frame(width: side * 0.84, height: side * 0.84)
                    .rotationEffect(.degrees(-38 + phase * 300))
                Circle()
                    .fill(.white)
                    .frame(width: 4, height: 4)
                    .offset(x: side * 0.33)
                    .rotationEffect(.degrees(-27 + phase * 175))
                Circle()
                    .fill(.white.opacity(0.65))
                    .frame(width: 3, height: 3)
                    .offset(x: side * 0.42)
                    .rotationEffect(.degrees(142 - phase * 130))
                VEKAIDMark()
                    .stroke(highContrast ? AnyShapeStyle(Color.white) : AnyShapeStyle(VEKAIDMark.silver),
                            style: StrokeStyle(lineWidth: max(2, side * 0.59 * 18 / 160), lineCap: .round, lineJoin: .round))
                    .frame(width: side * 0.59, height: side * 0.59)
                    .shadow(color: .white.opacity(0.23), radius: 9)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Only the selected root's content moves. Keeping the same view identity preserves
/// NavigationStack, input, and scroll state, and leaves system tab/navigation bars alone.
private struct VEKAIDSectionEntrance: ViewModifier {
    let started: TimeInterval?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast

    func body(content: Content) -> some View {
        let reduce = appReduceMotion || systemReduceMotion
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: started == nil || reduce)) { _ in
            let pose = started.map {
                NativeSectionMotion.sample(
                    elapsed: ProcessInfo.processInfo.systemUptime - $0,
                    reduceMotion: reduce,
                    increasedContrast: appContrast || systemContrast == .increased
                )
            } ?? .resting
            content
                .scaleEffect(CGFloat(pose.scale))
                .offset(y: CGFloat(pose.offsetY))
                .opacity(pose.opacity)
        }
    }
}

extension View {
    func vekaidSectionEntrance(started: TimeInterval?) -> some View {
        modifier(VEKAIDSectionEntrance(started: started))
    }
}

// MARK: - Haptic feedback (refinement lot 4)

/// Tactile confirmation of a real result, never decoration: a saved mission or project, an answer
/// checked. iOS 17+ through SwiftUI; the system haptics setting turns it off for everyone who
/// prefers so. Nothing on iOS 16.
private struct VEKAIDSuccessFeedback<T: Equatable>: ViewModifier {
    let trigger: T
    let condition: (T, T) -> Bool

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.sensoryFeedback(.success, trigger: trigger, condition: condition)
        } else {
            content
        }
    }
}

private struct VEKAIDAnswerFeedback: ViewModifier {
    let correct: Bool?

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.sensoryFeedback(trigger: correct) { _, new in
                new.map { $0 ? SensoryFeedback.success : SensoryFeedback.warning }
            }
        } else {
            content
        }
    }
}

extension View {
    func vekaidSuccessFeedback<T: Equatable>(trigger: T, when condition: @escaping (T, T) -> Bool) -> some View {
        modifier(VEKAIDSuccessFeedback(trigger: trigger, condition: condition))
    }

    func vekaidAnswerFeedback(correct: Bool?) -> some View {
        modifier(VEKAIDAnswerFeedback(correct: correct))
    }
}
