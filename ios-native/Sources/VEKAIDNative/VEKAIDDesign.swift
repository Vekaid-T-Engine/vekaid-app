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

    // MARK: Direction A — graphite, silver and desaturated titanium (owner selected, 26 Dec 2026)
    // Keep numerical colors here; semantic roles preserve readability and accessibility.
    // Silver and platinum identify actions. Titanium is desaturated and used for depth,
    // not as a sky-blue surface. Success, warning and error remain distinct.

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
        static let graphite = RGB(0x08090B)              // deep graphite
        static let surface = RGB(0x171A1F)               // dark surface
        static let silver = RGB(0xA9AFB7)                // metallic silver
        static let softWhite = RGB(0xEDEFF2)             // soft white
        static let titanium = RGB(0xA9AFB7)              // metallic silver, main
        static let titaniumBright = RGB(0xEDEFF2)        // platinum, luminous
        static let titaniumDeep = RGB(0x353F4B)          // desaturated titanium, deep
        static let titaniumInteractive = RGB(0xD1D5DA)  // reserved for states that need a stronger cue
        // Derived steps, documented here rather than scattered in screens.
        static let surfaceRaised = RGB(0x20242A)         // lifted graphite for primary cards and secondary buttons
        static let mutedText = RGB(0xC5C9CE)             // silver lightened for body text (≥ 7:1 on graphite)
        static let selectedSurface = RGB(0xEDEFF2)       // soft white touched by titanium: the dock's active capsule
        static let floating = RGB(0x292D33)              // floating windows
    }

    /// Paper palette already used by Academy. Keep it separate from the owner-approved
    /// graphite palette, and share the same semantic roles instead of duplicating values.
    enum PaperPalette {
        static let canvas = Palette.softWhite
        static let surface = RGB(0xE6E8EB)
        static let surfaceRaised = RGB(0xDDE0E4)
        static let floating = RGB(0xFFFFFF)
        static let ink = Palette.surface
        static let muted = RGB(0x50545A)
        static let accent = Palette.titaniumDeep
        static let border = Palette.mutedText
        static let correct = RGB(0x19634A)
        static let incorrect = RGB(0x942F32)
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
        var color: Color {
            let paper: RGB
            switch self {
            case .background: paper = PaperPalette.canvas
            case .secondary: paper = PaperPalette.surface
            case .primary: paper = PaperPalette.surfaceRaised
            case .floating: paper = PaperPalette.floating
            }
            return VEKAIDTheme.editorialColor(dark: rgb, light: paper)
        }
    }

    /// Dynamic semantic colors: only Academy opts into paper; the rest retains graphite.
    static func editorialColor(dark: Int, light: Int) -> Color {
        editorialColor(dark: RGB(dark), light: RGB(light))
    }

    private static func editorialColor(dark: RGB, light: RGB) -> Color {
        #if canImport(UIKit)
        return Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .light ? light : dark
            return UIColor(red: CGFloat(rgb.red) / 255, green: CGFloat(rgb.green) / 255,
                           blue: CGFloat(rgb.blue) / 255, alpha: 1)
        })
        #else
        return dark.color
        #endif
    }

    // Surfaces and text (previous roles keep their names, so every screen follows).
    static let backdrop = editorialColor(dark: Palette.graphite, light: PaperPalette.canvas)
    static let surface = editorialColor(dark: Palette.surface, light: PaperPalette.surface)
    static let surfaceRaised = editorialColor(dark: Palette.surfaceRaised, light: PaperPalette.surfaceRaised)
    static let floating = editorialColor(dark: Palette.floating, light: PaperPalette.floating)
    static let ink = editorialColor(dark: Palette.softWhite, light: PaperPalette.ink)
    static let muted = editorialColor(dark: Palette.mutedText, light: PaperPalette.muted)     // 0.72 grey failed the contrast audit (9 Dec); this one is lighter
    static let paper = Palette.softWhite.color
    static let onPaper = Palette.graphite.color

    // Semantic roles.
    static let accent = editorialColor(dark: Palette.silver, light: PaperPalette.accent)                       // main accent: progress, tint, links
    static let accentSecondary = editorialColor(dark: Palette.softWhite, light: PaperPalette.accent)        // secondary accent, small accented text
    static let selected = Palette.titaniumBright.color               // selected marks on graphite
    static let selectedSurface = Palette.selectedSurface.color       // a selected element drawn as a light surface
    static let selectedFill = Palette.titaniumDeep.color             // a selected segment behind light text
    static let pressed = Palette.titaniumDeep.color                  // pressed outline
    // Primary controls sit on graphite; titanium identifies the action, not the whole block.
    static let primaryAction = editorialColor(dark: Palette.floating, light: PaperPalette.surfaceRaised)
    static let focus = Palette.titaniumInteractive.color             // focus ring and strongest interactive cue
    static let metallicHighlight = editorialColor(dark: Palette.silver, light: PaperPalette.muted)              // metallic reflection
    static let glassTint = Palette.silver.color.opacity(0.04)      // tint of Liquid Glass surfaces
    static let progress = editorialColor(dark: Palette.softWhite, light: PaperPalette.accent)                     // progress indicators
    static let interactiveSurface = surface            // a tappable card's fill
    static let accessibleAccent = editorialColor(dark: Palette.softWhite, light: PaperPalette.accent)       // accent for text, high-contrast safe
    /// The app-wide control tint: desaturated silver on dark, titanium on paper.
    static let tint = editorialColor(dark: Palette.silver, light: PaperPalette.accent)

    // Neutral paper, fixed rather than system appearance dependent; only reading views opt in.
    static let readingCanvas = PaperPalette.canvas.color
    static let readingInk = PaperPalette.ink.color
    static let readingMuted = PaperPalette.muted.color
    static let readingAccent = PaperPalette.accent.color
    static let readingBorder = PaperPalette.border.color
    static let readingSelected = PaperPalette.surfaceRaised.color
    static let readingAnswerSurface = PaperPalette.floating.color
    static let readingCorrect = PaperPalette.correct.color
    static let readingIncorrect = PaperPalette.incorrect.color

    /// The silver V and its metallic sheen, with a titanium reflection at the far end: felt
    /// rather than seen. The V's geometry never changes.
    static let liquidSilver = LinearGradient(stops: [
        .init(color: Palette.softWhite.color, location: 0),
        .init(color: Palette.silver.color, location: 0.55),
        .init(color: Palette.titaniumBright.color, location: 1)
    ], startPoint: .topLeading, endPoint: .bottomTrailing)
}

/// A restrained, deterministic material texture. No moving particles, network assets or timers.
/// The same texture adapts to graphite and paper and disappears in accessibility reading modes.
struct VEKAIDSurfaceTexture: View {
    var paper = false
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AppStorage(NativeReadingMode.preferenceKey) private var simplifiedReading = false

    var body: some View {
        if systemContrast != .increased && !appContrast && !reduceTransparency && !simplifiedReading {
            Canvas(rendersAsynchronously: true) { context, size in
                guard size.width > 0, size.height > 0,
                      size.width.isFinite, size.height.isFinite else { return }
                // A fixed-density, bounded field avoids a per-frame random number or animation.
                let step = max(6.0, max(size.width, size.height) / 180)
                let columns = max(1, Int(ceil(size.width / step)))
                let rows = max(1, Int(ceil(size.height / step)))
                let tone = paper ? Color.black : Color.white
                var grain = Path()
                var flecks = Path()
                for row in 0..<rows {
                    for column in 0..<columns {
                        let seed = (row * 173 + column * 257 + row * column * 31) % 97
                        let x = CGFloat(column) * step + CGFloat(seed % 7) * step / 7
                        let y = CGFloat(row) * step + CGFloat(seed % 5) * step / 5
                        let radius: CGFloat = seed % 9 == 0 ? 0.62 : 0.33
                        let rect = CGRect(x: x, y: y, width: radius * 2, height: radius * 2)
                        if seed % 9 == 0 { flecks.addEllipse(in: rect) }
                        else { grain.addEllipse(in: rect) }
                    }
                }
                context.fill(grain, with: .color(tone.opacity(paper ? 0.065 : 0.10)))
                context.fill(flecks, with: .color(tone.opacity(paper ? 0.08 : 0.14)))
                // Sparse, smooth brushed contours — decorative material, not interface grid lines.
                var contours = Path()
                let count = min(22, max(1, Int(ceil(size.height / 42))))
                for index in 0..<count {
                    let y = CGFloat(index) * 42 + 12
                    contours.move(to: CGPoint(x: -10, y: y + 9))
                    contours.addQuadCurve(to: CGPoint(x: size.width + 10, y: y - 22),
                                          control: CGPoint(x: size.width * 0.55, y: y + 27))
                }
                context.stroke(contours, with: .color(tone.opacity(paper ? 0.018 : 0.038)), lineWidth: 0.45)
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}

struct VEKAIDAtmosphere: View {
    var animated = false
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                VEKAIDTheme.backdrop
                if !highContrast && !reduceTransparency && colorScheme == .dark {
                    LinearGradient(
                        colors: [VEKAIDTheme.Palette.surface.color, VEKAIDTheme.Palette.graphite.color],
                        startPoint: .top, endPoint: .bottom
                    )
                    // A static titanium reflection gives dark screens depth without additional motion.
                    RadialGradient(colors: [VEKAIDTheme.Palette.titaniumDeep.color.opacity(0.62), .clear],
                                   center: .topTrailing, startRadius: 0, endRadius: proxy.size.width * 1.15)
                    RadialGradient(colors: [VEKAIDTheme.Palette.silver.color.opacity(0.075), .clear],
                                   center: .bottomLeading, startRadius: 0, endRadius: proxy.size.width * 0.9)
                }
                if animated && !highContrast && !reduceTransparency && colorScheme == .dark {
                    VEKAIDLiquidSilverAtmosphere(
                        moving: !systemReduceMotion && !appReduceMotion && scenePhase == .active
                    )
                }
                if !animated || colorScheme == .light || highContrast || reduceTransparency {
                    VEKAIDSurfaceTexture(paper: colorScheme == .light)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Original graphite/silver light ribbons. One lightweight decorative canvas per active surface,
/// with a fixed pose for reduced motion and no animation outside the active scene.
private struct VEKAIDLiquidSilverAtmosphere: View {
    let moving: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: !moving)) { context in
            let phase = moving
                ? context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 14) * 2 * Double.pi / 14
                : 0
            Canvas { graphics, size in
                let w = size.width
                let h = size.height
                guard w > 0, h > 0 else { return }
                let drift = CGFloat(sin(phase))
                let counter = CGFloat(cos(phase))
                let field = Path(CGRect(origin: .zero, size: size))
                graphics.fill(field, with: .radialGradient(
                    Gradient(colors: [Color(white: 0.72).opacity(0.31), .clear]),
                    center: CGPoint(x: w * (0.50 + 0.30 * drift), y: h * (0.20 + 0.14 * counter)),
                    startRadius: 0, endRadius: max(w, h) * 0.56))
                // Broad silver ribbons, not hairlines: low-cost filled curves with moving contours.
                for index in 0..<4 {
                    let i = CGFloat(index)
                    let offset = h * (0.09 + i * 0.12)
                    let y = h * 0.20 + offset + h * 0.045 * drift
                    let thickness = h * (0.10 + i * 0.012)
                    var ribbon = Path()
                    ribbon.move(to: CGPoint(x: -w * 0.2, y: y))
                    ribbon.addCurve(to: CGPoint(x: w * 1.2, y: y - h * 0.13 * counter),
                                    control1: CGPoint(x: w * 0.20, y: y + h * (0.18 + 0.08 * drift)),
                                    control2: CGPoint(x: w * 0.68, y: y - h * (0.19 + 0.05 * counter)))
                    ribbon.addCurve(to: CGPoint(x: -w * 0.2, y: y + thickness),
                                    control1: CGPoint(x: w * 0.68, y: y - h * (0.13 + 0.05 * counter) + thickness),
                                    control2: CGPoint(x: w * 0.20, y: y + h * (0.13 + 0.08 * drift) + thickness))
                    ribbon.closeSubpath()
                    let gradient = Gradient(stops: [
                        .init(color: .clear, location: 0),
                        .init(color: Color(white: 0.26).opacity(0.32), location: 0.26),
                        .init(color: Color(white: 0.88).opacity(0.22), location: 0.48),
                        .init(color: Color(white: 0.72).opacity(0.10), location: 0.72),
                        .init(color: .clear, location: 1)])
                    graphics.fill(ribbon, with: .linearGradient(gradient,
                        startPoint: CGPoint(x: 0, y: y - thickness),
                        endPoint: CGPoint(x: w, y: y + thickness)))
                    graphics.stroke(ribbon, with: .color(.white.opacity(0.09)), lineWidth: 1.4)
                }
            }
        }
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
                if !solid && tier == .raised {
                    shape.strokeBorder(LinearGradient(
                        colors: [VEKAIDTheme.Palette.silver.color.opacity(0.22), .clear, .clear],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ), lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
    }
}

/// Video 07: only opt-in nested surfaces use native concentric corners.
enum VEKAIDNestedGeometry {
    static let missionPanelRadius: CGFloat = 24
    static let academyAnswerGroupRadius: CGFloat = 24
    static let academyAnswerInset: CGFloat = 8
}

extension View {
    @ViewBuilder
    func vekaidConcentricContainer(radius: CGFloat, enabled: Bool = true) -> some View {
        #if compiler(>=6.2) && os(iOS)
        if #available(iOS 26.0, *), enabled {
            self.containerShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        } else {
            self
        }
        #else
        self
        #endif
    }

    /// The background and optional answer-state outline follow the same geometry.
    /// No clipping, gestures, content shape or accessibility changes are introduced.
    @ViewBuilder
    func vekaidConcentricSurface(_ fill: Color, fallbackRadius: CGFloat, border: Color? = nil) -> some View {
        #if compiler(>=6.2) && os(iOS)
        if #available(iOS 26.0, *) {
            self.background(fill, in: ConcentricRectangle())
                .overlay {
                    if let border {
                        ConcentricRectangle().stroke(border, lineWidth: 2)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
        } else {
            vekaidLegacyNestedSurface(fill, radius: fallbackRadius, border: border)
        }
        #else
        vekaidLegacyNestedSurface(fill, radius: fallbackRadius, border: border)
        #endif
    }

    private func vekaidLegacyNestedSurface(_ fill: Color, radius: CGFloat, border: Color?) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        return self.background(fill, in: shape)
            .overlay {
                if let border {
                    shape.strokeBorder(border, lineWidth: 2)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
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
                content.buttonStyle(.glassProminent).controlSize(.large).tint(VEKAIDTheme.selectedFill)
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
                                                              : VEKAIDTheme.ink.opacity(highContrast ? 0.72 : 0.16)),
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
/** A small, original VEKAID guide. This is decorative status feedback, not an AI
    assistant or a new control. Its expressions follow actual UI state. */
struct NativeGuideCompanion: View {
    enum Mood: Equatable { case welcome, searching, success, review, complete }
    var mood: Mood = .welcome
    var size: CGFloat = 56

    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @AppStorage(NativeReadingMode.preferenceKey) private var simplifiedReading = false

    private var celebrating: Bool { mood == .success || mood == .complete }
    private var expression: Color {
        switch mood {
        case .success, .complete: return VEKAIDTheme.readingCorrect
        case .welcome, .searching, .review: return VEKAIDTheme.Palette.softWhite.color
        }
    }

    var body: some View {
        if !typeSize.isAccessibilitySize && !simplifiedReading &&
            systemContrast != .increased && !appContrast {
            ZStack {
                // Compact titanium housing, face visor and the existing V as a crest.
                RoundedRectangle(cornerRadius: size * 0.30)
                    .fill(LinearGradient(colors: [
                        VEKAIDTheme.Palette.silver.color,
                        VEKAIDTheme.Palette.titaniumDeep.color,
                        VEKAIDTheme.Palette.surface.color
                    ], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay {
                        RoundedRectangle(cornerRadius: size * 0.30)
                            .strokeBorder(VEKAIDTheme.Palette.softWhite.color.opacity(0.55), lineWidth: 0.9)
                    }
                    .frame(width: size * 0.86, height: size * 0.73)
                    .offset(y: size * 0.07)
                RoundedRectangle(cornerRadius: size * 0.19)
                    .fill(VEKAIDTheme.Palette.graphite.color)
                    .frame(width: size * 0.72, height: size * 0.46)
                    .offset(y: size * 0.10)
                VEKAIDMark()
                    .stroke(VEKAIDTheme.Palette.softWhite.color,
                            style: StrokeStyle(lineWidth: size * 0.044, lineCap: .round, lineJoin: .round))
                    .frame(width: size * 0.23, height: size * 0.23)
                    .offset(y: -size * 0.35)
                HStack(spacing: size * 0.16) {
                    ForEach(0..<2, id: \.self) { _ in
                        Capsule()
                            .fill(VEKAIDTheme.Palette.softWhite.color)
                            .frame(width: size * 0.085,
                                   height: size * (celebrating ? 0.095 : 0.15))
                    }
                }
                .offset(x: mood == .searching ? size * 0.05 : 0, y: size * 0.045)
                Path { path in
                    let mid = size / 2
                    let y = size * 0.66
                    path.move(to: CGPoint(x: mid - size * 0.075, y: y))
                    path.addQuadCurve(to: CGPoint(x: mid + size * 0.075, y: y),
                                      control: CGPoint(x: mid, y: y + size * (celebrating ? 0.10 : mood == .review ? 0.0 : 0.045)))
                }
                .stroke(VEKAIDTheme.Palette.softWhite.color,
                        style: StrokeStyle(lineWidth: size * 0.027, lineCap: .round))
                if celebrating {
                    Circle()
                        .fill(expression)
                        .overlay { Circle().strokeBorder(VEKAIDTheme.Palette.softWhite.color, lineWidth: 0.8) }
                        .frame(width: size * 0.10, height: size * 0.10)
                        .offset(x: size * 0.31, y: -size * 0.12)
                }
            }
            .frame(width: size, height: size)
            .animation(systemReduceMotion || appReduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.82), value: mood)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}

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

