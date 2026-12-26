import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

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
    static let pageInset: CGFloat = 22
    static let sectionGap: CGFloat = 24
    static let cardInset: CGFloat = 16
    static let corner: CGFloat = 16

    // MARK: Graphite × Liquid Silver × Subtle Titanium Blue (owner-validated, 13 December 2026)
    // The only place in the app where colour values are written. Screens use the semantic roles
    // below, never a raw value (VEKAIDColorTokenTests). Success, warning and error keep the
    // system's semantic colours. Direction: about 85 % neutral surfaces, 10 % silver and white,
    // at most 5 % titanium blue, and always subordinate to contrast and accessibility.

    /// A colour as 8-bit sRGB, so tests can measure its contrast.
    struct RGB: Equatable {
        let red: Int, green: Int, blue: Int
        init(_ hex: Int) { red = (hex >> 16) & 0xFF; green = (hex >> 8) & 0xFF; blue = hex & 0xFF }
        var color: Color { Color(red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255) }

        /// WCAG 2.x relative luminance.
        var luminance: Double {
            func channel(_ value: Int) -> Double {
                let c = Double(value) / 255
                return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
        }

        func contrast(with other: RGB) -> Double {
            let (a, b) = (luminance, other.luminance)
            return (max(a, b) + 0.05) / (min(a, b) + 0.05)
        }
    }

    /// The official palette.
    enum Palette {
        static let graphite = RGB(0x0B0D10)              // deep graphite
        static let surface = RGB(0x12161B)               // dark surface
        static let silver = RGB(0xAEB7C2)                // metallic silver
        static let softWhite = RGB(0xF3F5F7)             // soft white
        static let titanium = RGB(0x7298C9)              // titanium blue, main
        static let titaniumBright = RGB(0xB7D2F2)        // titanium blue, luminous
        static let titaniumDeep = RGB(0x405D82)          // titanium blue, deep
        static let titaniumInteractive = RGB(0x4E7BFF)  // reserved for states that need a stronger cue
        // Derived steps, documented here rather than scattered in screens.
        static let surfaceRaised = RGB(0x1A1F26)         // lifted graphite for primary cards and secondary buttons
        static let mutedText = RGB(0xC5CCD5)             // silver lightened for body text (≥ 7:1 on graphite)
        static let selectedSurface = RGB(0xDCE6F2)       // soft white touched by titanium: the dock's active capsule
        static let floating = RGB(0x252C35)              // floating windows (owner-validated, 13 Dec 2026)
    }

    /// Dark-mode surface hierarchy (owner lesson, 13 December 2026): the higher a surface sits,
    /// the lighter it is, so depth reads without heavy borders or shadows. Every surface of the
    /// app takes one of these four levels; `VEKAIDColorTokenTests` checks the order and contrast.
    enum Elevation: Int, CaseIterable {
        case background   // graphite #0B0D10: screens
        case secondary    // #12161B: secondary cards, list rows, quiet panels
        case primary      // #1A1F26: the primary card of a screen, plan cards, secondary buttons
        case floating     // #252C35: sheets, global search, dock fallback, floating windows

        var rgb: RGB {
            switch self {
            case .background: Palette.graphite
            case .secondary: Palette.surface
            case .primary: Palette.surfaceRaised
            case .floating: Palette.floating
            }
        }
        var color: Color { rgb.color }
    }

    /// Dynamic semantic colors: only Academy opts into paper; the rest retains graphite.
    static func editorialColor(dark: Int, light: Int) -> Color {
        #if canImport(UIKit)
        return Color(uiColor: UIColor { traits in
            let rgb = RGB(traits.userInterfaceStyle == .light ? light : dark)
            return UIColor(red: CGFloat(rgb.red) / 255, green: CGFloat(rgb.green) / 255,
                           blue: CGFloat(rgb.blue) / 255, alpha: 1)
        })
        #else
        return RGB(dark).color
        #endif
    }

    // Surfaces and text (previous roles keep their names, so every screen follows).
    static let backdrop = editorialColor(dark: 0x0B0D10, light: 0xF3F5F7)
    static let surface = editorialColor(dark: 0x12161B, light: 0xE8ECF0)
    static let surfaceRaised = editorialColor(dark: 0x1A1F26, light: 0xE0E6EC)
    static let floating = editorialColor(dark: 0x252C35, light: 0xFFFFFF)
    static let ink = editorialColor(dark: 0xF3F5F7, light: 0x10151C)
    static let muted = editorialColor(dark: 0xC5CCD5, light: 0x56606A)     // 0.72 grey failed the contrast audit (9 Dec); this one is lighter
    static let paper = Palette.softWhite.color
    static let onPaper = Palette.graphite.color

    // Semantic roles.
    static let accent = Palette.titanium.color                       // main accent: progress, tint, links
    static let accentSecondary = editorialColor(dark: 0xB7D2F2, light: 0x405D82)        // secondary accent, small accented text
    static let selected = Palette.titaniumBright.color               // selected marks on graphite
    static let selectedSurface = Palette.selectedSurface.color       // a selected element drawn as a light surface
    static let selectedFill = Palette.titaniumDeep.color             // a selected segment behind light text
    static let pressed = Palette.titaniumDeep.color                  // pressed outline
    // Primary controls sit on graphite; titanium identifies the action, not the whole block.
    static let primaryAction = Palette.floating.color
    static let focus = Palette.titaniumInteractive.color             // focus ring and strongest interactive cue
    static let metallicHighlight = editorialColor(dark: 0xAEB7C2, light: 0x56606A)              // metallic reflection
    static let glassTint = Palette.titanium.color.opacity(0.10)      // tint of Liquid Glass surfaces
    static let progress = Palette.titanium.color                     // progress indicators
    static let interactiveSurface = Palette.surface.color            // a tappable card's fill
    static let accessibleAccent = editorialColor(dark: 0xB7D2F2, light: 0x405D82)       // accent for text, high-contrast safe
    /// The app-wide control tint (links, toggles, pickers): titanium, 6.5:1 on graphite.
    static let tint = editorialColor(dark: 0x7298C9, light: 0x405D82)

    /// The silver V and its metallic sheen, with a titanium reflection at the far end: felt
    /// rather than seen. The V's geometry never changes.
    static let liquidSilver = LinearGradient(stops: [
        .init(color: Palette.softWhite.color, location: 0),
        .init(color: Palette.silver.color, location: 0.55),
        .init(color: Palette.titaniumBright.color, location: 1)
    ], startPoint: .topLeading, endPoint: .bottomTrailing)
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
                    LinearGradient(
                        colors: [VEKAIDTheme.Palette.graphite.color, VEKAIDTheme.backdrop],
                        startPoint: .top, endPoint: .bottom
                    )
                    // A titanium reflection in one corner, static and faint: felt before it is seen.
                    RadialGradient(colors: [VEKAIDTheme.Palette.titaniumDeep.color.opacity(0.12), .clear],
                                   center: .topTrailing, startRadius: 0, endRadius: proxy.size.width * 0.95)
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
                    // Primary level: lighter than the secondary cards around it, so it leads.
                    shape.fill(VEKAIDTheme.surfaceRaised)
                        .shadow(color: .black.opacity(solid ? 0 : 0.14), radius: 8, y: 3)
                } else {
                    shape.fill(solid ? VEKAIDTheme.surfaceRaised : VEKAIDTheme.surface)
                }
            }
            .overlay {
                // Depth comes from the elevation; the hairline stays faint (strong with Increase Contrast).
                shape.strokeBorder(VEKAIDTheme.ink.opacity(solid ? 0.54 : (tier == .raised ? 0.12 : 0.06)), lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

/// One compatibility boundary for official Apple Liquid Glass. iOS 16–18 retains the
/// established VEKAID appearance; there is no synthetic effect on modern iOS.
enum VEKAIDSystemGlass {
    static var available: Bool {
        #if compiler(>=6.2) && os(iOS)
        if #available(iOS 26.0, *) { return true }
        #endif
        return false
    }
}

struct VEKAIDGlassGroup<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        #if compiler(>=6.2) && os(iOS)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 12) { content() }
        } else { content() }
        #else
        content()
        #endif
    }
}

struct VEKAIDSystemGlassTrack<S: Shape>: View {
    let shape: S
    var body: some View {
        #if compiler(>=6.2) && os(iOS)
        if #available(iOS 26.0, *) {
            Color.clear.glassEffect(.regular, in: shape)
        } else { legacy }
        #else
        legacy
        #endif
    }
    private var legacy: some View {
        shape.fill(.ultraThinMaterial)
            .overlay(shape.fill(VEKAIDTheme.Elevation.secondary.color.opacity(0.65)))
    }
}

/// Adopt system button styles directly where a stand-alone action is appropriate.
/// App-specific accessibility options retain the established large/opaque controls.
private struct VEKAIDSystemAction: ViewModifier {
    let emphasis: VEKAIDActionStyle.Emphasis
    @Environment(\.vekaidLargerTouchTargets) private var enlarged
    @Environment(\.vekaidIncreasedContrast) private var highContrast
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @ViewBuilder func body(content: Content) -> some View {
        #if compiler(>=6.2) && os(iOS)
        if #available(iOS 26.0, *), !enlarged, !highContrast, !appReduceMotion {
            if emphasis == .primary {
                content.buttonStyle(.glassProminent).controlSize(.large).tint(VEKAIDTheme.tint)
            } else {
                content.buttonStyle(.glass).controlSize(.large)
            }
        } else {
            content.buttonStyle(VEKAIDActionStyle(emphasis: emphasis))
        }
        #else
        content.buttonStyle(VEKAIDActionStyle(emphasis: emphasis))
        #endif
    }
}

extension View {
    func vekaidSystemAction(emphasis: VEKAIDActionStyle.Emphasis) -> some View {
        modifier(VEKAIDSystemAction(emphasis: emphasis))
    }
}

struct VEKAIDActionStyle: ButtonStyle {
    enum Emphasis: Equatable { case primary, secondary, quiet }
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
        let primary = emphasis == .primary && isEnabled
        let quiet = emphasis == .quiet
        let primaryFill = highContrast ? VEKAIDTheme.paper : VEKAIDTheme.primaryAction
        let primaryInk = highContrast ? VEKAIDTheme.onPaper : VEKAIDTheme.ink
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        configuration.label
            .font(primary ? .body.weight(.semibold) : .subheadline.weight(.semibold))
            .foregroundStyle(primary ? primaryInk : VEKAIDTheme.ink)
            .padding(.horizontal, quiet ? 8 : 16)
            .padding(.vertical, primary ? 14 : 9)
            .frame(minWidth: 48, minHeight: 48)
            .frame(minHeight: primary ? 52 : 48)
            .frame(minWidth: enlarged ? NativeTouchTargets.minimum(48, enlarged: true) : nil,
                   minHeight: enlarged ? NativeTouchTargets.minimum(48, enlarged: true) : nil)
            .background(shape.fill(primary ? primaryFill : (quiet ? Color.clear : VEKAIDTheme.surfaceRaised)))
            .overlay {
                // Pressed: the outline takes the titanium accent; the colour follows the gesture, never replaces it.
                if !quiet || configuration.isPressed || highContrast {
                    shape.strokeBorder(configuration.isPressed && isEnabled
                                       ? AnyShapeStyle(primary && highContrast ? VEKAIDTheme.onPaper : VEKAIDTheme.accent)
                                       : AnyShapeStyle(primary ? (highContrast ? VEKAIDTheme.onPaper : VEKAIDTheme.accessibleAccent).opacity(highContrast ? 0.8 : 0.65)
                                                              : Color.white.opacity(highContrast ? 0.72 : 0.16)),
                                       lineWidth: configuration.isPressed ? 1.5 : 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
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

