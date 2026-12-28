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
        static let mutedText = RGB(0xD5D8DD)             // silver lightened for body text (≥ 7:1 on graphite)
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

enum VEKAIDPrismForm: Int, CaseIterable, Equatable { case fan, stack, ascent, leaf, orbit }

private struct VEKAIDOpticsSectionKey: EnvironmentKey {
    static let defaultValue: VEKAIDPrismForm? = nil
}
private struct VEKAIDOpticsActiveKey: EnvironmentKey {
    static let defaultValue = true
}
private struct VEKAIDOpticsEngineKey: EnvironmentKey {
    static let defaultValue: LivingOpticsSpring? = nil
}
extension EnvironmentValues {
    var vekaidOpticsActive: Bool {
        get { self[VEKAIDOpticsActiveKey.self] }
        set { self[VEKAIDOpticsActiveKey.self] = newValue }
    }
    var vekaidOpticsEngine: LivingOpticsSpring? {
        get { self[VEKAIDOpticsEngineKey.self] }
        set { self[VEKAIDOpticsEngineKey.self] = newValue }
    }
    var vekaidOpticsSection: VEKAIDPrismForm? {
        get { self[VEKAIDOpticsSectionKey.self] }
        set { self[VEKAIDOpticsSectionKey.self] = newValue }
    }
}

struct VEKAIDAtmosphere: View {
    var animated = false
    var prismForm: VEKAIDPrismForm = .fan
    @Environment(\.vekaidOpticsSection) private var section
    @Environment(\.vekaidOpticsActive) private var active
    @AppStorage(NativeReadingMode.preferenceKey) private var simplifiedReading = false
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
                if (animated || section != nil) && !highContrast && !reduceTransparency && !simplifiedReading && colorScheme == .dark {
                    VEKAIDLiquidSilverAtmosphere(
                        moving: !systemReduceMotion && !appReduceMotion && scenePhase == .active,
                        playing: active,
                        form: section ?? prismForm
                    )
                } else {
                    VEKAIDSurfaceTexture(paper: colorScheme == .light)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Living Optics: one optical material and five related silhouettes. The geometry
/// shares equal arc-length samples, so gesture and settled forms share correspondence.
/// No touch interception, timers outside the foreground, or external assets.
private struct VEKAIDLiquidSilverAtmosphere: View {
    let moving: Bool
    let playing: Bool
    let form: VEKAIDPrismForm
    @Environment(\.vekaidOpticsEngine) private var sharedEngine
    @State private var localEngine = LivingOpticsSpring()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !moving || !playing)) { _ in
            // Sample once outside Canvas. Multiple tab hosts can draw the same frame
            // without advancing, resetting or retargeting the shared motion.
            let now = ProcessInfo.processInfo.systemUptime
            let shapes = (sharedEngine ?? localEngine).sample(form: form, time: now, moving: moving, shared: sharedEngine != nil)
            Canvas { graphics, size in
                guard size.width > 0, size.height > 0 else { return }
                let phase = moving ? CGFloat(now) * 0.54 : 0
                let w = size.width, h = size.height
                let silver = VEKAIDTheme.Palette.silver.color
                let white = VEKAIDTheme.Palette.softWhite.color
                let titanium = VEKAIDTheme.Palette.titaniumDeep.color
                let graphite = VEKAIDTheme.Palette.graphite.color
                let rect = Path(CGRect(origin: .zero, size: size))
                graphics.fill(rect, with: .radialGradient(
                    Gradient(colors: [titanium, VEKAIDTheme.Palette.surface.color, graphite]),
                    center: CGPoint(x: w * (0.44 + 0.18 * sin(phase * 0.47)),
                                    y: h * (0.28 + 0.17 * cos(phase * 0.51))),
                    startRadius: 0, endRadius: h * 0.77))
                // Broad optical layers extend past the display edges, rather than a corner ornament.
                for i in 0..<13 {
                    let u = CGFloat(i) / 12
                    let x = w * (u * 1.23 - 0.115), half = w * 0.11
                    let bend = w * (0.10 * sin(phase * 0.55 + u * 3) + 0.042)
                    let drift = w * 0.06 * sin(phase * 0.63 + u * 2)
                    var ribbon = Path()
                    ribbon.move(to: CGPoint(x: x-half-bend, y: -h*0.06))
                    ribbon.addCurve(to: CGPoint(x: x-half+bend, y: h*1.06),
                        control1: CGPoint(x: x-half+drift, y: h*0.22),
                        control2: CGPoint(x: x-half-bend, y: h*0.66))
                    ribbon.addLine(to: CGPoint(x: x+half+bend, y: h*1.06))
                    ribbon.addCurve(to: CGPoint(x: x+half-bend, y: -h*0.06),
                        control1: CGPoint(x: x+half-bend, y: h*0.66),
                        control2: CGPoint(x: x+half+drift, y: h*0.22))
                    ribbon.closeSubpath()
                    graphics.fill(ribbon, with: .linearGradient(Gradient(colors: [
                        silver.opacity(0.10), titanium.opacity(0.08), graphite.opacity(0.08),
                        silver.opacity(0.12), titanium.opacity(0.04)]),
                        startPoint: CGPoint(x: x-w*0.07, y: 0), endPoint: CGPoint(x: x+w*0.13, y: h)))
                }
                var optical = graphics
                optical.translateBy(x: w/2, y: h/2)
                optical.scaleBy(x: w/240, y: h/400)
                let excursion = sin(phase * 0.82) * 46, shineY = sin(phase * 0.66) * 80
                for (i, vertices) in shapes.enumerated() {
                    let q = CGFloat(i) / 7 - 1
                    let strength = 0.26 + 0.64 * pow(1 - abs(q), 0.65)
                    let bend = sin(phase * 0.9 - q * 1.9) * 5.3
                    let points = vertices.map { p in
                        CGPoint(x: p.x + bend * sin((p.y+200)/400 * .pi),
                                y: p.y + 2 * sin(phase + q*2 + p.x*0.018))
                    }
                    guard let first = points.first else { continue }
                    var pane = Path(); pane.move(to: first)
                    for j in points.indices {
                        let p = points[j], n = points[(j+1)%points.count]
                        let before = points[(j+points.count-1)%points.count]
                        let after = points[(j+2)%points.count]
                        pane.addCurve(to: n, control1: CGPoint(x: p.x+(n.x-before.x)/6, y: p.y+(n.y-before.y)/6),
                            control2: CGPoint(x: n.x-(after.x-p.x)/6, y: n.y-(after.y-p.y)/6))
                    }
                    pane.closeSubpath()
                    let drift = 34 * sin(phase*0.77+q*0.5)
                    let a = Double(strength) * 0.40
                    let start = CGPoint(x: -64+excursion*0.5, y: -224+drift)
                    let end = CGPoint(x: 62+excursion*0.2, y: 224+drift)
                    optical.fill(pane, with: .linearGradient(Gradient(stops: [
                        .init(color: titanium.opacity(a*0.14), location: 0),
                        .init(color: silver.opacity(a*0.43), location: 0.12),
                        .init(color: white.opacity(a*0.78), location: 0.23),
                        .init(color: silver.opacity(a*0.37), location: 0.35),
                        .init(color: titanium.opacity(a*0.085), location: 0.48),
                        .init(color: graphite.opacity(a*0.035), location: 0.60),
                        .init(color: titanium.opacity(a*0.22), location: 0.72),
                        .init(color: white.opacity(a*0.77), location: 0.83),
                        .init(color: silver.opacity(a*0.49), location: 0.91),
                        .init(color: titanium.opacity(a*0.16), location: 1)
                    ]), startPoint: start, endPoint: end))
                    optical.fill(pane, with: .radialGradient(Gradient(colors: [
                        white.opacity(a*0.28), silver.opacity(a*0.12), .clear]),
                        center: CGPoint(x: excursion+q*20,y: shineY+q*19), startRadius: 0, endRadius: 112))
                    optical.stroke(pane, with: .linearGradient(Gradient(colors: [
                        silver.opacity(a*0.10), white.opacity(a*0.65),
                        silver.opacity(a*0.08), white.opacity(a*0.72), silver.opacity(a*0.22)]),
                        startPoint: start, endPoint: end), lineWidth: 0.46)
                }
                // Optical contrast veil stays behind the foreground, not over controls.
                graphics.fill(rect, with: .linearGradient(Gradient(stops: [
                    .init(color: graphite.opacity(0.34), location: 0),
                    .init(color: graphite.opacity(0.19), location: 0.34),
                    .init(color: graphite.opacity(0.16), location: 0.49),
                    .init(color: graphite.opacity(0.66), location: 0.84),
                    .init(color: graphite.opacity(0.70), location: 1)
                ]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            }
            .modifier(LivingOpticsMaterialFinish())
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Metal finishes the native optical surface on newer systems. Older devices keep
/// the deterministic native Canvas grain. The foreground UI is never shader-filtered.
private struct LivingOpticsMaterialFinish: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 17.0, macOS 14.0, *) {
            content.colorEffect(ShaderLibrary.bundle(.module).vekaidOpticsGrain())
        } else {
            content.overlay { LivingOpticsGrain() }
        }
    }
}

/// Fixed emulsion texture: fine, irregular and non-flickering. Render independently of motion.
private struct LivingOpticsGrain: View {
    var body: some View {
        Canvas(rendersAsynchronously: true) { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let step: CGFloat = 2.5
            var light = Path(), dark = Path()
            let cols = min(400, Int(ceil(size.width/step))), rows = min(600, Int(ceil(size.height/step)))
            for y in 0..<rows {
                for x in 0..<cols {
                    let seed = (x*127 + y*313 + x*y*17) % 251
                    let px = CGFloat(x)*step + CGFloat(seed%11)*step/11
                    let py = CGFloat(y)*step + CGFloat(seed%13)*step/13
                    let r = CGFloat(seed%4+1)*0.16
                    let dot = CGRect(x:px,y:py,width:r,height:r)
                    if seed%2 == 0 { light.addRect(dot) } else { dark.addRect(dot) }
                }
            }
            context.fill(light, with: .color(.white.opacity(0.16)))
            context.fill(dark, with: .color(.black.opacity(0.25)))
        }.allowsHitTesting(false)
    }
}

final class LivingOpticsSpring {
    private let count = 96
    private lazy var forms = VEKAIDPrismForm.allCases.map { form in
        (0..<15).map { shape(form, index: $0) }
    }
    private var committed: VEKAIDPrismForm = .fan
    private var origin: [CGFloat] = [1, 0, 0, 0, 0]
    private var destination: [CGFloat] = [1, 0, 0, 0, 0]
    private var started: TimeInterval = 0
    private var previewWeights: [CGFloat]?
    private let settleDuration: TimeInterval = 0.42

    private func weights(_ form: VEKAIDPrismForm) -> [CGFloat] {
        VEKAIDPrismForm.allCases.map { $0 == form ? 1 : 0 }
    }

    // The timeline is a pure function of time: neither a hidden tab nor a second
    // Canvas may advance state or reset the morph when it appears.
    private func coefficients(at time: TimeInterval) -> [CGFloat] {
        if let previewWeights { return previewWeights }
        let t = CGFloat(max(0, min(1, (time - started) / settleDuration)))
        let eased = t * t * (3 - 2 * t)
        return zip(origin, destination).map { pair in pair.0 + (pair.1 - pair.0) * eased }
    }

    func select(_ form: VEKAIDPrismForm, moving: Bool) {
        committed = form
        let now = ProcessInfo.processInfo.systemUptime
        if !moving {
            previewWeights = nil
            origin = weights(form)
            destination = origin
        } else if previewWeights == nil {
            origin = coefficients(at: now)
            destination = weights(form)
        }
        started = now
    }

    /// Fractional logical tab index, not nearest tab. Reverse drags traverse
    /// exactly the same geometry and the existing native tab bar owns selection.
    func preview(position: CGFloat) {
        guard position.isFinite else { return }
        let x = max(0, min(CGFloat(VEKAIDPrismForm.allCases.count - 1), position))
        let low = Int(floor(x)), high = min(low + 1, VEKAIDPrismForm.allCases.count - 1)
        var w = Array(repeating: CGFloat.zero, count: VEKAIDPrismForm.allCases.count)
        w[low] = 1 - (x - CGFloat(low))
        w[high] += x - CGFloat(low)
        previewWeights = w
    }

    func endPreview() {
        guard let w = previewWeights else { return }
        origin = w
        destination = weights(committed)
        started = ProcessInfo.processInfo.systemUptime
        previewWeights = nil
    }

    func sample(form: VEKAIDPrismForm, time: TimeInterval, moving: Bool, shared: Bool) -> [[CGPoint]] {
        guard moving && shared else { return forms[form.rawValue] }
        let w = coefficients(at: time)
        let nonzero = w.indices.filter { w[$0] > 0.00001 }
        if nonzero.count == 1, let i = nonzero.first { return forms[i] }
        return (0..<15).map { i in
            (0..<count).map { j in
                var point = CGPoint.zero
                for k in nonzero {
                    point.x += forms[k][i][j].x * w[k]
                    point.y += forms[k][i][j].y * w[k]
                }
                return point
            }
        }
    }
    private func shape(_ form: VEKAIDPrismForm, index: Int) -> [CGPoint] {
        let u = CGFloat(index)/14, q = 2*u-1
        var p: [CGPoint] = []
        func add(_ x: CGFloat, _ y: CGFloat) { p.append(CGPoint(x:x,y:y)) }
        func arc(_ x: CGFloat,_ y: CGFloat,_ rx: CGFloat,_ ry: CGFloat,_ a: CGFloat,_ b: CGFloat) {
            for j in 0...24 { let t = a+(b-a)*CGFloat(j)/24; add(x+rx*cos(t),y+ry*sin(t)) }
        }
        switch form {
        case .fan:
            let silhouette: [(CGFloat,CGFloat)] = [(-112,-194),(-79,-194),(-75,-186),(-3,105),(0,113),(3,105),(75,-186),(79,-194),(112,-194),(110,-184),(23,172),(15,185),(0,195),(-15,185),(-23,172),(-110,-184)]
            for (x,y) in silhouette { add(x*(1-0.09*abs(q))+q*13,y+q*9) }
        case .stack:
            let x = -76+u*146, y = -4+q*6, hw = 34+8*u, hh = 188-10*abs(q), r: CGFloat = 30
            add(x,y-hh)
            arc(x+hw-r,y-hh+r,r,r,-.pi/2,0)
            arc(x+hw-r,y+hh-r,r,r,0,.pi/2)
            arc(x-hw+r,y+hh-r,r,r,.pi/2,.pi)
            arc(x-hw+r,y-hh+r,r,r,.pi,1.5 * .pi)
        case .ascent:
            let width = 114-52*u, top = -195+u*21, bottom = 173+u*18
            for j in 0...48 { let t=CGFloat(j)/48; add(7*(1-t)+width*pow(t,2.35),top+(bottom-top)*t) }
            for j in (0...48).reversed() { let t=CGFloat(j)/48; add(-7*(1-t)-width*pow(t,2.35),top+(bottom-top)*t) }
        case .leaf:
            let l = -122+u*111, r = l+132, t = -194+q*3, b = 194+q*3
            add((l+r)/2,t)
            arc(r-57,t+84,57,84,-.pi/2,0)
            arc(r-5,b-5,5,5,0,.pi/2)
            arc(l+57,b-84,57,84,.pi/2,.pi)
            arc(l+5,t+5,5,5,.pi,1.5 * .pi)
        case .orbit:
            for j in 0..<count { let t = CGFloat(j)/CGFloat(count)*2 * .pi - .pi/2
                add((67+22*(1-abs(q)))*cos(t)+q*27,(177-13*abs(q))*sin(t)+q*4) }
        }
        var lengths: [CGFloat] = [0]
        for i in p.indices { let a=p[i], b=p[(i+1)%p.count]; lengths.append(lengths[i]+hypot(b.x-a.x,b.y-a.y)) }
        var k=0
        return (0..<count).map { i in
            let d=lengths[p.count]*CGFloat(i)/CGFloat(count)
            while k<p.count-1 && lengths[k+1]<d { k+=1 }
            let a=p[k], b=p[(k+1)%p.count], f=(d-lengths[k])/max(0.0001,lengths[k+1]-lengths[k])
            return CGPoint(x:a.x+(b.x-a.x)*f,y:a.y+(b.y-a.y)*f)
        }
    }
}

/// Apple standard material for the primary content layer, distinct from Liquid Glass
/// navigation and controls. A graphite tint preserves Direction A and legibility.
/// Quiet cards avoid repeated backdrop blur over the animated optical field.
struct VEKAIDOpticalCardSurface: View {
    var raised = false
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.colorScheme) private var scheme
    @AppStorage(NativeReadingMode.preferenceKey) private var reading = false
    var body: some View {
        if opaque || systemContrast == .increased || appContrast || reading || scheme == .light {
            raised ? VEKAIDTheme.surfaceRaised : VEKAIDTheme.surface
        } else if raised {
            // Native SwiftUI backdrop sampling, with a separate brand tint. Keep this
            // on the leading panel only; stacking blur on each row is expensive.
            Rectangle().fill(.thinMaterial)
                .overlay {
                    LinearGradient(colors: [
                        VEKAIDTheme.Palette.surfaceRaised.color.opacity(0.76),
                        VEKAIDTheme.Palette.graphite.color.opacity(0.79)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing)
                }
        } else {
            LinearGradient(colors: [
                VEKAIDTheme.Palette.surface.color.opacity(0.68),
                VEKAIDTheme.Palette.graphite.color.opacity(0.73)
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

extension View {
    func vekaidOpticalCard(radius: CGFloat, raised: Bool = false) -> some View {
        background {
            VEKAIDOpticalCardSurface(raised: raised)
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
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
                    VEKAIDOpticalCardSurface(raised: true).clipShape(shape)
                        .shadow(color: .black.opacity(solid ? 0 : 0.14), radius: 8, y: 3)
                } else {
                    VEKAIDOpticalCardSurface().clipShape(shape)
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

    private var opticalMood: NativeVekMotion.Mood {
        switch mood {
        case .welcome: return .welcome
        case .searching: return .searching
        case .success: return .success
        case .review: return .review
        case .complete: return .complete
        }
    }

    var body: some View {
        if !typeSize.isAccessibilitySize && !simplifiedReading &&
            systemContrast != .increased && !appContrast {
            NativeVekCompanion(mood: opticalMood, size: size)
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

