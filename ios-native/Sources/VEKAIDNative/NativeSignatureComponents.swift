import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// Signature components restoring the historical Web identity (reference 4ed08898):
// graphite surfaces with hairlines, condensed headings, tracked kickers, a floating dock
// with a moving selection pill, the animated dot wave and the SKILLS/CODE/LAB/FLOW orbit.
// Everything here is decorative or navigational: no data, no network, no telemetry.

enum VEKAIDSignature {
    static let rowFill = VEKAIDTheme.surface
    static let rowFillContrast = VEKAIDTheme.surfaceRaised
    static let hairline = VEKAIDTheme.ink.opacity(0.13)
    static let hairlineContrast = VEKAIDTheme.ink.opacity(0.5)
    static let dockHeight: CGFloat = 66
    static let dockBottomGap: CGFloat = 8
    /// Bottom space each tab reserves so the floating dock never covers content.
    static var dockReservedSpace: CGFloat { dockHeight + dockBottomGap + 10 }

    /// Letter spacing for tracked labels. Only for alphabets written with separate letters:
    /// tracking would break joined scripts (Arabic, Devanagari) and is useless for CJK.
    static func labelTracking(for text: String) -> CGFloat {
        let separateLetters = text.unicodeScalars.allSatisfy { scalar in
            !scalar.properties.isAlphabetic
                || scalar.value <= 0x04FF                       // Latin, Greek, Cyrillic
                || (0x1E00...0x1EFF).contains(scalar.value)     // Latin Extended Additional (Vietnamese)
        }
        return separateLetters ? 1.4 : 0
    }
}

// MARK: - Dot wave

/// The Web's animated dot wave: a diagonal band of dots rising to the right.
/// Paused (one still frame) with Reduce Motion, in the background, or with high contrast.
struct VEKAIDDotField: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.scenePhase) private var phase
    @Environment(\.vekaidOpticsActive) private var tabActive
    var intensity: Double = 1

    private var still: Bool { systemReduceMotion || appReduceMotion || phase != .active || !tabActive }
    private var hidden: Bool { systemContrast == .increased || appContrast || reduceTransparency }

    var body: some View {
        Group {
            if hidden {
                Color.clear
            } else if still {
                VEKAIDDotWaveCanvas(time: 0, intensity: intensity)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                    VEKAIDDotWaveCanvas(time: context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: 3600), intensity: intensity)
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Pure drawing; `VEKAIDDotWave.sample` keeps the geometry testable without rendering.
private struct VEKAIDDotWaveCanvas: View {
    let time: Double
    let intensity: Double

    var body: some View {
        Canvas { context, size in
            guard size.width > 1, size.height > 1 else { return }
            for dot in VEKAIDDotWave.dots(columns: 44, rows: 22, time: time) {
                let radius = CGFloat(dot.radius)
                let x = CGFloat(dot.x) * size.width
                let y = CGFloat(dot.y) * size.height
                context.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)),
                             with: .color(.white.opacity(min(1, dot.opacity * intensity))))
            }
        }
    }
}

enum VEKAIDDotWave {
    struct Dot: Equatable { let x: Double; let y: Double; let radius: Double; let opacity: Double }

    /// Normalised dots (0...1). Deterministic for a given time, so tests can pin the motion.
    static func dots(columns: Int, rows: Int, time: Double) -> [Dot] {
        guard columns > 1, rows > 1 else { return [] }
        var out: [Dot] = []
        out.reserveCapacity(columns * rows)
        for row in 0..<rows {
            for column in 0..<columns {
                let u = Double(column) / Double(columns - 1)
                let v = Double(row) / Double(rows - 1)
                // Band centre rises from bottom-left to top-right, like the Web hero.
                let centre = 0.86 - 0.72 * u + 0.07 * sin(u * 5.2 + time * 0.55)
                let ripple = 0.035 * sin(u * 9 + v * 4 - time * 0.9)
                let distance = abs(v - centre)
                let band = max(0, 1 - distance / 0.42)
                let opacity = band * band * (0.18 + 0.62 * u)
                guard opacity > 0.02 else { continue }
                let crest = (column + row * 3).isMultiple(of: 7) && distance < 0.09
                out.append(Dot(x: u, y: min(1, max(0, v + ripple)),
                               radius: crest ? 1.2 : 0.7, opacity: opacity))
            }
        }
        return out
    }
}

// MARK: - Orbit

/// The historical SKILLS / CODE / LAB / FLOW orbit with the silver V. Decorative lettering only.
struct VEKAIDSignatureOrbit: View {
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    /// 0...1, one full sweep of the progress arc.
    var phase: Double = 0.18

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let ring = side * 0.66
            let line = Color.white.opacity(highContrast ? 0.6 : 0.3)
            let start = VEKAIDOrbitMotion.arcStart(phase)
            ZStack {
                Circle()
                    .stroke(line, style: StrokeStyle(lineWidth: 1, dash: [1.5, 5]))
                    .frame(width: side * 0.92, height: side * 0.92)
                Circle().stroke(line, lineWidth: 1).frame(width: ring, height: ring)
                Circle().stroke(line, lineWidth: 1).frame(width: side * 0.36, height: side * 0.36)
                Circle()
                    .fill(Color(white: 0.06))
                    .overlay(Circle().stroke(Color.white.opacity(highContrast ? 0.8 : 0.45), lineWidth: 1))
                    .frame(width: side * 0.28, height: side * 0.28)
                Path { p in
                    let c = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
                    p.move(to: CGPoint(x: c.x - ring / 2, y: c.y)); p.addLine(to: CGPoint(x: c.x + ring / 2, y: c.y))
                    p.move(to: CGPoint(x: c.x, y: c.y - ring / 2)); p.addLine(to: CGPoint(x: c.x, y: c.y + ring / 2))
                }
                .stroke(line, lineWidth: 0.8)
                Circle()
                    .trim(from: 0, to: VEKAIDOrbitMotion.arcLength)
                    // The sweep carries a titanium reflection; the rings, words and V stay silver.
                    .stroke(highContrast ? Color.white : VEKAIDTheme.accentSecondary,
                            style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .frame(width: ring, height: ring)
                    .rotationEffect(.degrees(start))
                Circle()
                    .fill(.white)
                    .frame(width: 7, height: 7)
                    .offset(x: ring / 2)
                    .rotationEffect(.degrees(start + VEKAIDOrbitMotion.arcLength * 360))
                    .shadow(color: (highContrast ? Color.white : VEKAIDTheme.accent).opacity(0.7), radius: 4)
                VEKAIDMark()
                    .stroke(highContrast ? AnyShapeStyle(Color.white) : AnyShapeStyle(VEKAIDMark.silver),
                            style: StrokeStyle(lineWidth: max(2, side * 0.16 * 18 / 160), lineCap: .round, lineJoin: .round))
                    .frame(width: side * 0.16, height: side * 0.16)
                // The original mark stays intact. The four labels need room:
                // in the 80pt product hero they collide with the V, so keep
                // only the genuine orbit and mark there.
                if side >= 140 {
                    orbitWord("SKILLS").offset(y: -side * 0.5 + 8)
                    orbitWord("LAB").offset(y: side * 0.5 - 8)
                    orbitWord("FLOW").offset(x: -side * 0.5 + 18)
                    orbitWord("CODE").offset(x: side * 0.5 - 18)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func orbitWord(_ word: String) -> some View {
        Text(verbatim: word)
            .font(.system(size: 11, weight: .medium))
            .tracking(0.8)
            .foregroundStyle(Color.white.opacity(highContrast ? 1 : 0.82))
    }
}

enum VEKAIDOrbitMotion {
    static let period: Double = 14
    static let arcLength: Double = 0.24
    /// Starting angle in degrees for a phase in 0...1 (clamped), measured like `rotationEffect`.
    static func arcStart(_ phase: Double) -> Double {
        let p = min(1, max(0, phase))
        return 90 + p * 360
    }
    static func phase(at seconds: Double) -> Double {
        (seconds.truncatingRemainder(dividingBy: period) + period).truncatingRemainder(dividingBy: period) / period
    }
}

// MARK: - Type

struct VEKAIDKicker: View {
    let text: String
    var body: some View {
        // One line, never hyphenated ("INTELLI-GENCE" at large text sizes, Dot's SDK 26 review):
        // a brand word shrinks a little instead. Decorative and hidden from VoiceOver.
        Text(verbatim: text.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(3.2)
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .allowsTightening(true)
            .layoutPriority(1)
            .foregroundStyle(VEKAIDTheme.ink.opacity(0.94))
            .accessibilityHidden(true)
    }
}

/// Silver V, tracked brand kicker and a hairline: the Web's "VEKAID / INTELLIGENCE" row.
struct VEKAIDBrandRow: View {
    let kicker: String
    var hairlineOpacity: Double = 0.24

    var body: some View {
        HStack(spacing: 10) {
            VEKAIDMark()
                .stroke(VEKAIDMark.silver, style: StrokeStyle(lineWidth: 22 * 18 / 160, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22)
            VEKAIDKicker(text: kicker)
            Rectangle().fill(.white.opacity(hairlineOpacity)).frame(height: 1)
        }
        .accessibilityHidden(true)
    }
}

/// Screen introduction used as the header of a list's first section: brand row and one
/// existing, already translated sentence. Not uppercased, unlike ordinary section headers.
struct VEKAIDScreenIntro: View {
    let kicker: String
    let summary: String
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast

    var body: some View {
        let contrast = systemContrast == .increased || appContrast
        VStack(alignment: .leading, spacing: 12) {
            Text(summary)
                .font(.subheadline.weight(.regular))
                .foregroundStyle(VEKAIDTheme.ink.opacity(contrast ? 1 : 0.94))
                .fixedSize(horizontal: false, vertical: true)
        }
        .textCase(nil)
        .padding(.top, 4)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// `Section(title) { … }` with the Web's tracked caps label.
/// An optional screen intro can lead the header of a list's first section.
struct VEKAIDSection<Content: View>: View {
    private let title: String
    private let intro: VEKAIDScreenIntro?
    private let content: Content

    init<S: StringProtocol>(_ title: S, intro: VEKAIDScreenIntro? = nil, @ViewBuilder content: () -> Content) {
        self.title = String(title)
        self.intro = intro
        self.content = content()
    }

    var body: some View {
        Section {
            content
        } header: {
            VEKAIDIntroHeader(intro: intro) { VEKAIDSectionLabel(title) }
        }
    }
}

/// Section header with an optional screen intro above the ordinary label.
struct VEKAIDIntroHeader<Label: View>: View {
    let intro: VEKAIDScreenIntro?
    @ViewBuilder let label: () -> Label

    var body: some View {
        if let intro {
            VStack(alignment: .leading, spacing: 14) {
                intro
                label()
            }
        } else {
            label()
        }
    }
}

/// The Web's tracked caps section label ("COMPÉTENCES SUIVIES").
struct VEKAIDSectionLabel: View {
    private let title: String

    init<S: StringProtocol>(_ title: S) {
        self.title = String(title)
    }

    var body: some View {
        Text(verbatim: title)
            .font(.subheadline.weight(.semibold))
            .textCase(nil)
            // Small caps on graphite: the system secondary grey failed the contrast audit (9 Dec).
            .foregroundStyle(VEKAIDTheme.ink.opacity(0.82))
    }
}

/// Large, light, tightly tracked headline like the Web hero. Scales with Dynamic Type.
struct VEKAIDHeadline: View {
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 35
    let text: String

    init(text: String) {
        self.text = text
    }
    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .semibold))
            .tracking(-0.65)
            .foregroundStyle(VEKAIDTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Lists

/// A `List` restyled as graphite cards over the VEKAID atmosphere. Rows, sections,
/// identifiers and behaviour are the caller's, unchanged.
struct VEKAIDSignatureList<Content: View>: View {
    @Environment(\.layoutDirection) private var direction
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AppStorage(NativeReadingMode.preferenceKey) private var reading = false
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    private var solidRows: Bool { highContrast || reduceTransparency || reading }
    private let content: Content
    private let editorial: Bool

    init(editorial: Bool = false, @ViewBuilder content: () -> Content) {
        self.editorial = editorial
        self.content = content()
    }

    var body: some View {
        let list = List {
            Group { content }
                .listRowBackground(editorial && !solidRows ? Color.clear
                                   : (highContrast ? VEKAIDSignature.rowFillContrast : VEKAIDSignature.rowFill))
                .listRowSeparatorTint(highContrast ? VEKAIDSignature.hairlineContrast : VEKAIDSignature.hairline)
        }
        Group {
            if editorial { list.listStyle(.plain) }
            else { list.listStyle(.insetGrouped) }
        }
        // Force the underlying UIKit collection to rebuild only if its writing direction changes.
        // Root state, account, draft bindings and navigation remain outside this identity.
        .id(direction)
        .scrollContentBackground(.hidden)
        .background { VEKAIDSignatureBackdrop() }
    }
}

/// `Form` with the same graphite rows, hairlines and backdrop as `VEKAIDSignatureList`.
struct VEKAIDSignatureForm<Content: View>: View {
    @Environment(\.layoutDirection) private var direction
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @AppStorage(NativeReadingMode.preferenceKey) private var reading = false
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    private var solidRows: Bool { highContrast || reduceTransparency || reading }
    private let content: Content
    private let calm: Bool

    init(calm: Bool = false, @ViewBuilder content: () -> Content) {
        self.calm = calm
        self.content = content()
    }

    var body: some View {
        Form {
            Group { content }
                .listRowBackground(highContrast ? VEKAIDSignature.rowFillContrast
                                   : (solidRows ? VEKAIDSignature.rowFill : Color.clear))
                .listRowSeparatorTint(highContrast ? VEKAIDSignature.hairlineContrast : VEKAIDSignature.hairline)
        }
        // Force the underlying UIKit collection to rebuild only if its writing direction changes.
        // Root state, account, draft bindings and navigation remain outside this identity.
        .id(direction)
        .scrollContentBackground(.hidden)
        .background { if calm { Color.black.ignoresSafeArea() } else { VEKAIDSignatureBackdrop() } }
    }
}

/// Atmosphere plus a soft dot wave behind the large title.
struct VEKAIDSignatureBackdrop: View {
    var body: some View { VEKAIDAtmosphere() }
}

// MARK: - Motion tokens (post-recette lot)

/// Shared timing for interaction feedback. Springs are interruptible: a new touch retargets
/// the running animation instead of waiting for it to finish.
enum VEKAIDMotionTokens {
    /// Pressed dock items shrink slightly under the finger, then spring back.
    static let pressScale: CGFloat = 0.94
    static let pressResponse = 0.22
    static let pressDamping = 0.72
    static var press: Animation { .spring(response: pressResponse, dampingFraction: pressDamping) }
    /// Decorative hero elements (dot wave, orbit) ease in once, from slightly smaller.
    static let entranceDuration = 0.6
    static let entranceScale: CGFloat = 0.96
}

/// Pressed state of a dock item: immediate, interruptible, and reduced to an opacity change
/// with Reduce Motion.
struct VEKAIDDockButtonStyle: ButtonStyle {
    let reduceMotion: Bool
    let pressChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? VEKAIDMotionTokens.pressScale : 1)
            .animation(reduceMotion ? nil : VEKAIDMotionTokens.press, value: configuration.isPressed)
            .onChange(of: configuration.isPressed, perform: pressChanged)
    }
}

/// One-time entrance of a decorative element; shown at once with Reduce Motion.
private struct VEKAIDEntrance: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        let visible = shown || systemReduceMotion || appReduceMotion
        content
            .opacity(visible ? 1 : 0)
            .scaleEffect(visible ? 1 : VEKAIDMotionTokens.entranceScale)
            .onAppear {
                guard !shown else { return }
                if systemReduceMotion || appReduceMotion {
                    shown = true
                } else {
                    withAnimation(.easeOut(duration: VEKAIDMotionTokens.entranceDuration)) { shown = true }
                }
            }
    }
}

extension View {
    /// Eases a decorative element in on first appearance.
    func vekaidEntrance() -> some View { modifier(VEKAIDEntrance()) }
}

// MARK: - Dock

/// The five original VEKAID dock icons, drawn from the Web dock's SVG paths (`v23-core.js`,
/// viewBox 24, stroke 1.8, round caps and joins). No SF Symbol replaces them.
enum VEKAIDDockGlyph: String, CaseIterable {
    case today, work, learn, intel, you

    /// Video 09: optical balance of the original 24-point outlines, not a layout shift.
    /// The house carries more stroke mass at its base; the cap carries more at its top.
    /// A restrained 1.25/24 nudge is a candidate for visual review. System SF Symbols
    /// and the other original glyphs do not get an unmeasured correction.
    func opticalYOffset(for size: CGFloat) -> CGFloat {
        let gridOffset: CGFloat
        switch self {
        case .today: gridOffset = -1.25
        case .learn: gridOffset = 1.25
        case .work, .intel, .you: gridOffset = 0
        }
        return gridOffset * size / 24
    }
}

struct VEKAIDDockGlyphShape: Shape {
    let glyph: VEKAIDDockGlyph

    func path(in rect: CGRect) -> Path {
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func poly(_ points: [CGPoint], close: Bool) {
            p.move(to: points[0]); points.dropFirst().forEach { p.addLine(to: $0) }
            if close { p.closeSubpath() }
        }
        switch glyph {
        case .today:   // M4 10.5 12 4l8 6.5V20H4z  M9 20v-6h6v6
            poly([pt(4, 10.5), pt(12, 4), pt(20, 10.5), pt(20, 20), pt(4, 20)], close: true)
            poly([pt(9, 20), pt(9, 14), pt(15, 14), pt(15, 20)], close: false)
        case .work:    // rect 4,6 16x14 rx2  M9 6V4h6v2  M4 11h16
            p.addRoundedRect(in: CGRect(x: 4, y: 6, width: 16, height: 14), cornerSize: CGSize(width: 2, height: 2))
            poly([pt(9, 6), pt(9, 4), pt(15, 4), pt(15, 6)], close: false)
            poly([pt(4, 11), pt(20, 11)], close: false)
        case .learn:   // m3 8 9-4 9 4-9 4z  M6 10.5V15c3 2 9 2 12 0v-4.5
            poly([pt(3, 8), pt(12, 4), pt(21, 8), pt(12, 12)], close: true)
            p.move(to: pt(6, 10.5)); p.addLine(to: pt(6, 15))
            p.addCurve(to: pt(18, 15), control1: pt(9, 17), control2: pt(15, 17))
            p.addLine(to: pt(18, 10.5))
        case .intel:   // circle 12,12 r8  M12 7v5l3 2
            p.addEllipse(in: CGRect(x: 4, y: 4, width: 16, height: 16))
            poly([pt(12, 7), pt(12, 12), pt(15, 14)], close: false)
        case .you:     // gear path + circle 12,11.5 r3
            poly([pt(10, 3), pt(14, 3), pt(15, 6), pt(18, 5), pt(20, 8), pt(18, 11), pt(20, 14), pt(18, 17),
                  pt(15, 16), pt(14, 20), pt(10, 20), pt(9, 16), pt(6, 17), pt(4, 14), pt(6, 11), pt(4, 8),
                  pt(6, 5), pt(9, 6)], close: true)
            p.addEllipse(in: CGRect(x: 9, y: 8.5, width: 6, height: 6))
        }
        let scale = min(rect.width, rect.height) / 24
        return p.applying(CGAffineTransform(translationX: rect.midX - 12 * scale, y: rect.midY - 12 * scale)
            .scaledBy(x: scale, y: scale))
    }
}

/// An original dock icon at the Web's stroke weight (1.8 on a 24 grid).
struct VEKAIDDockIcon: View {
    let glyph: VEKAIDDockGlyph
    var size: CGFloat = 22

    var body: some View {
        VEKAIDDockGlyphShape(glyph: glyph)
            .stroke(style: StrokeStyle(lineWidth: 1.8 * size / 24, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .offset(y: glyph.opticalYOffset(for: size))
            .accessibilityHidden(true)
    }
}

/// The Web's `vekNativeIcon` entrance of the newly active icon: from 2 pt lower at 92 %,
/// 280 ms on the dock easing. None with Reduce Motion.
struct VEKAIDDockIconPop: ViewModifier {
    let active: Bool
    let reduceMotion: Bool
    @State private var settled = true

    func body(content: Content) -> some View {
        content
            .scaleEffect(settled ? 1 : 0.92)
            .offset(y: settled ? 0 : 2)
            .onChange(of: active) { nowActive in
                guard nowActive, !reduceMotion else { return }
                settled = false
                withAnimation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.28)) { settled = true }
            }
    }
}

struct VEKAIDDockItem<ID: Hashable>: Identifiable {
    let id: ID
    let title: String
    let glyph: VEKAIDDockGlyph
    let identifier: String
}

/// Layout of the dock's items, in the dock's own left-to-right space: equal widths, 5 pt inset,
/// 2 pt spacing. Pure, so the drag rules are unit-tested.
struct VEKAIDDockGeometry: Equatable {
    static let inset: CGFloat = 5
    static let spacing: CGFloat = 2
    let width: CGFloat
    let count: Int

    var itemWidth: CGFloat {
        guard count > 0 else { return 0 }
        return max(0, (width - 2 * Self.inset - Self.spacing * CGFloat(count - 1)) / CGFloat(count))
    }

    func center(of index: Int) -> CGFloat {
        Self.inset + itemWidth / 2 + CGFloat(index) * (itemWidth + Self.spacing)
    }

    /// The indicator's centre follows the finger, held between the first and last items.
    func clamped(_ x: CGFloat) -> CGFloat {
        guard count > 0 else { return x }
        return min(max(x, center(of: 0)), center(of: count - 1))
    }

    func nearest(to x: CGFloat) -> Int {
        guard count > 1, itemWidth > 0 else { return 0 }
        let step = (clamped(x) - center(of: 0)) / (itemWidth + Self.spacing)
        return min(max(Int(step.rounded()), 0), count - 1)
    }
}

/// The historical drag rules of the Web dock (PRs #136, #140, #141, 1–2 December 2026).
enum VEKAIDDockDragRule {
    /// Horizontal travel that turns a touch into a drag.
    static let threshold: CGFloat = 5
    /// A touch that first moves mostly vertically, beyond this, is never a dock drag.
    static let verticalAbandon: CGFloat = 8
    /// A tap delivered right after a drag is the end of that drag, not a new choice.
    static let tapSuppression: TimeInterval = 0.35
    /// Indicator glide: 220 ms on the Web's `cubic-bezier(.22,1,.36,1)`.
    static let glide = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.22)

    enum Decision: Equatable { case undecided, drag, abandon }

    static func decide(_ translation: CGSize) -> Decision {
        let dx = abs(translation.width), dy = abs(translation.height)
        if dy > verticalAbandon && dy > dx { return .abandon }
        if dx >= threshold && dx >= dy { return .drag }
        return .undecided
    }
}

/// Floating dock replacing the system tab bar (which stays underneath, hidden, so each
/// tab keeps its own navigation and scroll state). Re-selecting a tab calls `onReselect`.
///
/// Historical behaviour restored: a light capsule sits behind the active item; a horizontal
/// drag makes it follow the finger in real time (held between the first and last items),
/// previews the nearest item, and selects it on release. A cancelled touch puts it back.
/// Taps and VoiceOver activation select as before.
/// The dock's surface (refinement lot 5). On iOS 26, built with the iOS 26 SDK: the system's own
/// Liquid Glass, tinted with the historical graphite so the dock keeps its identity. Earlier
/// systems, and builds made with an older SDK, keep the material and graphite veil of build 26.
/// Increase Contrast and Reduce Transparency still get the opaque fill (see VEKAIDDock).
struct VEKAIDDockSurface<S: Shape>: View {
    let shape: S

    var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            // A light titanium tint in the glass, so the dock reads as VEKAID without turning blue.
            Color.clear.glassEffect(.regular.interactive(), in: shape)
        } else {
            legacy
        }
        #else
        legacy
        #endif
    }

    private var legacy: some View {
        shape.fill(.ultraThinMaterial)
            // 0.72 let bright content behind the dock lower its labels' contrast (audit, 9 Dec).
            .overlay(shape.fill(VEKAIDTheme.floating.opacity(0.86)))
    }
}

private struct VEKAIDDockBend: Shape {
    var center: CGFloat
    var lift: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(center, lift) }
        set { (center, lift) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        let radius = min(22, rect.width / 2, rect.height / 2)
        let top = rect.minY
        let left = rect.minX + radius
        let right = rect.maxX - radius
        let peak = min(max(center, left), right)
        let leading = max(left, peak - 32)
        let trailing = min(right, peak + 32)
        let raised = top - lift
        return Path { path in
            path.move(to: CGPoint(x: left, y: top))
            path.addLine(to: CGPoint(x: leading, y: top))
            path.addCurve(to: CGPoint(x: peak, y: raised),
                          control1: CGPoint(x: (leading + peak) / 2, y: top),
                          control2: CGPoint(x: (leading + peak) / 2, y: raised))
            path.addCurve(to: CGPoint(x: trailing, y: top),
                          control1: CGPoint(x: (peak + trailing) / 2, y: raised),
                          control2: CGPoint(x: (peak + trailing) / 2, y: top))
            path.addLine(to: CGPoint(x: right, y: top))
            path.addArc(center: CGPoint(x: right, y: top + radius), radius: radius,
                        startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
            path.addArc(center: CGPoint(x: right, y: rect.maxY - radius), radius: radius,
                        startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
            path.addArc(center: CGPoint(x: left, y: rect.maxY - radius), radius: radius,
                        startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
            path.addArc(center: CGPoint(x: left, y: top + radius), radius: radius,
                        startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
            path.closeSubpath()
        }
    }
}

struct VEKAIDDock<ID: Hashable>: View {
    let items: [VEKAIDDockItem<ID>]
    @Binding var selection: ID
    var onReselect: (ID) -> Void = { _ in }
    var onOpticalPreview: (CGFloat) -> Void = { _ in }
    var onOpticalEnd: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.layoutDirection) private var layoutDirection
    @ScaledMetric(relativeTo: .caption2) private var iconSize: CGFloat = 22
    @State private var width: CGFloat = 0
    @State private var dragX: CGFloat?
    @State private var pressedItem: ID?
    @State private var decision: VEKAIDDockDragRule.Decision = .undecided
    @State private var ignoreTapsUntil = Date.distantPast
    @GestureState private var touching = false


    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    private var rtl: Bool { layoutDirection == .rightToLeft }
    /// Items in visual order, left to right: the dock lays out left to right in every language
    /// and reverses its items for right-to-left ones, so finger and indicator share one space.
    private var visual: [VEKAIDDockItem<ID>] { rtl ? items.reversed() : items }
    private var geometry: VEKAIDDockGeometry { VEKAIDDockGeometry(width: width, count: items.count) }
    private var selectedIndex: Int { visual.firstIndex { $0.id == selection } ?? 0 }
    private var previewIndex: Int? { dragX.map { geometry.nearest(to: $0) } }
    private var indicatorX: CGFloat { dragX.map { geometry.clamped($0) } ?? geometry.center(of: selectedIndex) }
    private var glide: Animation? { reduceMotion ? nil : VEKAIDDockDragRule.glide }

    var body: some View {
        let hitShape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let pressedCenter = visual.firstIndex { $0.id == pressedItem }.map { geometry.center(of: $0) }
        let bend = !reduceMotion && (dragX != nil || pressedCenter != nil)
        let shape = VEKAIDDockBend(center: dragX != nil ? indicatorX : (pressedCenter ?? indicatorX),
                                   lift: bend ? 6 : 0)
        HStack(spacing: VEKAIDDockGeometry.spacing) {
            ForEach(Array(visual.enumerated()), id: \.element.id) { index, item in
                dockButton(item, index: index)
            }
        }
        .padding(VEKAIDDockGeometry.inset)
        .frame(height: VEKAIDSignature.dockHeight)
        .background {
            ZStack {
                if highContrast || reduceTransparency {
                    shape.fill(VEKAIDTheme.floating)   // the dock floats: top elevation, opaque
                } else {
                    VEKAIDDockSurface(shape: shape)
                }
                GeometryReader { proxy in
                    indicator(height: proxy.size.height)
                        .onAppear { width = proxy.size.width }
                        .onChange(of: proxy.size.width) { width = $0 }
                }
            }
        }
        .overlay {
            shape.stroke(Color.white.opacity(highContrast ? 0.6 : 0.20), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .contentShape(hitShape)
        .coordinateSpace(name: "vekaid.dock")
        .highPriorityGesture(dragGesture, including: .all)
        .onChange(of: touching) { isTouching in
            // GestureState can reset before onEnded. Defer cancellation to allow
            // the completed drag to commit its selection first.
            guard !isTouching else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if !touching && dragX != nil { cancelDrag() }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .shadow(color: .black.opacity(0.24), radius: 8, y: 3)
        .padding(.horizontal, 12)
        .padding(.bottom, VEKAIDSignature.dockBottomGap)
        .accessibilityElement(children: .contain)
        .accessibilityAdjustableAction { direction in
            let delta = direction == .increment ? 1 : -1
            guard !visual.isEmpty else { return }
            let target = min(max(selectedIndex + delta, 0), visual.count - 1)
            guard visual[target].id != selection else { return }
            selectionHaptic()
            withAnimation(glide) { selection = visual[target].id }
        }
    }

    private func indicator(height: CGFloat) -> some View {
        Capsule()
            .fill(highContrast ? Color.white : VEKAIDTheme.accessibleAccent)
            .frame(width: max(0, min(32, geometry.itemWidth - 8)), height: 3)
            .position(x: indicatorX, y: 4)
            .opacity(width > 0 ? 1 : 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: VEKAIDDockDragRule.threshold, coordinateSpace: .named("vekaid.dock"))
            .updating($touching) { _, state, _ in state = true }
            .onChanged { value in
                if decision == .undecided { decision = VEKAIDDockDragRule.decide(value.translation) }
                guard decision == .drag else { return }
                let before = previewIndex
                dragX = value.location.x   // no animation: the capsule is under the finger
                if !reduceMotion && visual.count > 1 {
                    let first = geometry.center(of: 0), last = geometry.center(of: visual.count - 1)
                    let fraction = max(0, min(1, (value.location.x - first) / max(1, last - first)))
                    onOpticalPreview((rtl ? 1 - fraction : fraction) * CGFloat(visual.count - 1))
                }
                if let before, before != previewIndex { selectionHaptic() }   // a tick per item crossed
            }
            .onEnded { value in
                defer { decision = .undecided; onOpticalEnd() }
                let completed = decision == .drag || (decision == .undecided && VEKAIDDockDragRule.decide(value.translation) == .drag)
                guard completed, width > 0, !visual.isEmpty else { dragX = nil; return }
                ignoreTapsUntil = Date().addingTimeInterval(VEKAIDDockDragRule.tapSuppression)
                let target = visual[geometry.nearest(to: value.location.x)].id
                if target != selection { selectionHaptic() }
                withAnimation(glide) {
                    dragX = nil
                    if target != selection { selection = target }
                }
            }
    }

    /// Selection haptic (post-recette motion lot `fd325bc`): on a new section, and on each item
    /// crossed while dragging, as a picker does. Follows the system haptics setting.
    private func selectionHaptic() {
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }

    private func cancelDrag() {
        onOpticalEnd()
        decision = .undecided
        withAnimation(glide) { dragX = nil }
    }

    private func dockButton(_ item: VEKAIDDockItem<ID>, index: Int) -> some View {
        let selected = item.id == selection
        return Button {
            guard dragX == nil, Date() >= ignoreTapsUntil else { return }
            if selected {
                onReselect(item.id)
            } else {
                selectionHaptic()
                withAnimation(glide) { selection = item.id }
            }
        } label: {
            dockLabel(item, selected: selected)
                .foregroundStyle((previewIndex ?? selectedIndex) == index && !highContrast
                                 ? VEKAIDTheme.accessibleAccent : Color(white: highContrast ? 1 : 0.95))
            .contentShape(Rectangle())
        }
        .buttonStyle(VEKAIDDockButtonStyle(reduceMotion: reduceMotion) { pressed in
            withAnimation(reduceMotion || dragX != nil ? nil : VEKAIDMotionTokens.press) {
                if pressed {
                    pressedItem = item.id
                } else if pressedItem == item.id {
                    pressedItem = nil
                }
            }
        })
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityIdentifier(item.identifier)
        // VoiceOver reads the items in the reading order of the language, whatever the drawing order.
        .accessibilitySortPriority(Double(items.count - (items.firstIndex { $0.id == item.id } ?? 0)))
        .accessibilityShowsLargeContentViewer {
            Label { Text(item.title) } icon: { VEKAIDDockIcon(glyph: item.glyph) }
        }
    }

    private func dockLabel(_ item: VEKAIDDockItem<ID>, selected: Bool) -> some View {
        VStack(spacing: 3) {
            VEKAIDDockIcon(glyph: item.glyph, size: min(iconSize, 30))
                .modifier(VEKAIDDockIconPop(active: selected, reduceMotion: reduceMotion))
            Text(item.title)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .allowsTightening(true)   // "Accueil", "Académie" were reported clipped (9 Dec)
                .environment(\.layoutDirection, layoutDirection)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#if os(iOS)
/// Observe the active system tab bar only. Horizontal scrubbing and ordinary taps
/// remain owned by UIKit. A vertical pan cancels the tentative button press.
private struct VEKAIDVerticalTabGuard: UIViewControllerRepresentable {
    var opticalEngine: LivingOpticsSpring?
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.vekaidReduceMotion) private var appReduce
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @AppStorage(NativeReadingMode.preferenceKey) private var reading = false

    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.engine = opticalEngine
        // No decorative interpolation when its background is intentionally hidden.
        // Native UIKit navigation remains available in every accessibility mode.
        controller.motionAllowed = !reduce && !appReduce && !opaque && !reading
            && contrast != .increased && !appContrast && phase == .active
        controller.configureScrub()
    }

    /// One public, non-cancelling observer per system tab bar, shared across tabs.
    /// UIKit's own recognizers still own taps, scrubbing and the Liquid Glass cursor.
    final class OpticalScrub: UIPanGestureRecognizer, UIGestureRecognizerDelegate {
        weak var engine: LivingOpticsSpring?
        var motionAllowed = true
        func installObservation() {
            addTarget(self, action: #selector(track(_:)))
            delegate = self
            cancelsTouchesInView = false
            delaysTouchesBegan = false
            delaysTouchesEnded = false
            maximumNumberOfTouches = 1
        }
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            let d = translation(in: view)
            return motionAllowed && abs(d.x) > abs(d.y)
        }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
        @objc private func track(_ recognizer: UIPanGestureRecognizer) {
            guard let bar = view as? UITabBar, let count = bar.items?.count, count > 1 else {
                engine?.endPreview(); return
            }
            switch state {
            case .began, .changed:
                guard motionAllowed else { engine?.endPreview(); return }
                let x = location(in: bar).x
                let width = bar.bounds.width
                let index = x / max(1, width) * CGFloat(count) - 0.5
                let logical = bar.effectiveUserInterfaceLayoutDirection == .rightToLeft
                    ? CGFloat(count - 1) - index : index
                engine?.preview(position: logical)
            case .ended, .cancelled, .failed:
                engine?.endPreview()
            default: break
            }
        }
    }

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        weak var engine: LivingOpticsSpring?
        var motionAllowed = true
        func configureScrub() {
            guard let bar = tabBarController?.tabBar, let engine else { return }
            let observer: OpticalScrub
            if let installed = bar.gestureRecognizers?.compactMap({ $0 as? OpticalScrub }).first {
                observer = installed
            } else {
                observer = OpticalScrub(target: nil, action: nil)
                observer.installObservation()
                bar.addGestureRecognizer(observer)
            }
            observer.engine = engine
            observer.motionAllowed = motionAllowed
            if !motionAllowed { engine.endPreview() }
        }
        private lazy var vertical: UIPanGestureRecognizer = {
            let pan = UIPanGestureRecognizer(target: self, action: #selector(consume(_:)))
            pan.maximumNumberOfTouches = 1
            pan.cancelsTouchesInView = true
            pan.delegate = self
            return pan
        }()

        override func loadView() {
            view = UIView(frame: .zero)
            view.isUserInteractionEnabled = false
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            configureScrub()
            guard let bar = tabBarController?.tabBar, vertical.view !== bar else { return }
            bar.addGestureRecognizer(vertical)
        }

        override func viewDidDisappear(_ animated: Bool) {
            vertical.view?.removeGestureRecognizer(vertical)
            super.viewDidDisappear(animated)
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            let delta = vertical.translation(in: vertical.view)
            return abs(delta.y) > abs(delta.x)
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            guard let bar = vertical.view, let target = other.view else { return false }
            return other !== gestureRecognizer && !(other is OpticalScrub) && other is UIPanGestureRecognizer && (target === bar || target.isDescendant(of: bar))
        }

        @objc private func consume(_ pan: UIPanGestureRecognizer) {
            // No change to the selected tab or to any navigation path.
        }
    }
}
#endif

extension View {
    /// Applied to each tab's NavigationStack: hides the system tab bar.
    /// The root now reserves space with a single safe-area inset around the whole TabView.
    /// Do not reserve it again per child; that would create a double bottom gap.
    @ViewBuilder
    func vekaidDockHost(opticalEngine: LivingOpticsSpring? = nil) -> some View {
        if VEKAIDSystemGlass.available {
            #if os(iOS)
            self.background { VEKAIDVerticalTabGuard(opticalEngine: opticalEngine).allowsHitTesting(false) }
            #else
            self
            #endif
        } else {
            self.toolbar(.hidden, for: .tabBar)
        }
    }
}

// MARK: - Navigation bar typography

#if canImport(UIKit)
/// Professional system typography, with Dynamic Type and the existing Graphite navigation.
enum VEKAIDNavigationAppearance {
    private static var installed = false

    static func install() {
        guard !installed else { return }
        installed = true
        // The iOS 26 system owns scroll-edge glass, navigation and toolbars.
        // Do not install an opaque UINavigationBarAppearance over them.
        if VEKAIDSystemGlass.available { return }
        let large = UIFontMetrics(forTextStyle: .largeTitle)
            .scaledFont(for: UIFont.systemFont(ofSize: 34, weight: .semibold))
        let inline = UIFontMetrics(forTextStyle: .headline)
            .scaledFont(for: UIFont.systemFont(ofSize: 17, weight: .semibold))
        let ink = UIColor(white: 0.98, alpha: 1)
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        // Nearly opaque once content scrolls: at 0.55 the large intro text below showed through
        // the inline title (Academy, build 26 physical review). The blur keeps the graphite depth.
        scrolled.backgroundColor = UIColor(white: 0.02, alpha: 0.92)
        scrolled.shadowColor = .clear
        let edge = UINavigationBarAppearance()
        edge.configureWithTransparentBackground()
        for appearance in [scrolled, edge] {
            appearance.largeTitleTextAttributes = [.font: large, .foregroundColor: ink, .kern: -0.4]
            appearance.titleTextAttributes = [.font: inline, .foregroundColor: ink]
        }
        let bar = UINavigationBar.appearance()
        bar.standardAppearance = scrolled
        bar.compactAppearance = scrolled
        bar.scrollEdgeAppearance = edge
    }
}
#endif


// MARK: - Product surfaces (19 Dec: purpose-specific compositions, not a reskinned List)
struct NativeProductCanvas<Content: View>: View {
    private let content: Content
    private let ambientMotion: Bool
    private let prismForm: VEKAIDPrismForm
    init(ambientMotion: Bool = false, prismForm: VEKAIDPrismForm = .fan, @ViewBuilder content: () -> Content) {
        self.ambientMotion = ambientMotion
        self.prismForm = prismForm
        self.content = content()
    }

    var body: some View {
        GeometryReader { viewport in
            let width = min(viewport.size.width, 700)
            let inset = min(VEKAIDTheme.pageInset, width / 4)
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 16) {
                    content
                }
                // Give every child a finite proposal BEFORE padding, even when a
                // localized label or an image has a very large intrinsic width.
                .frame(width: max(0, width - inset * 2), alignment: .leading)
                .padding(.horizontal, inset)
                .padding(.top, 12)
                .padding(.bottom, 28)
                .frame(width: viewport.size.width, alignment: .center)
            }
            .frame(width: viewport.size.width, height: viewport.size.height)
            .clipped()
            .scrollDismissesKeyboard(.interactively)
        }
        .background { VEKAIDAtmosphere(animated: ambientMotion, prismForm: prismForm) }
    }
}

/// Native scroll-linked feedback; animation never changes layout or the hit target.
private struct VEKAIDScrollReveal: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.dynamicTypeSize) private var type

    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 17.0, *), !systemReduceMotion, !appReduceMotion,
           systemContrast != .increased, !appContrast, !type.isAccessibilitySize {
            content.scrollTransition(.interactive, axis: .vertical) { effect, phase in
                effect.scaleEffect(phase.isIdentity ? 1 : 0.94)
                    .offset(y: phase.isIdentity ? 0 : 8)
                    .opacity(phase.isIdentity ? 1 : 0.92)
            }
        } else {
            content
        }
    }
}

extension View {
    func vekaidScrollReveal() -> some View { modifier(VEKAIDScrollReveal()) }
}

// Reversible native navigation motion, disabled for Reduce Motion.
private struct VEKAIDZoomSource<ID: Hashable>: ViewModifier {
    let id: ID
    let namespace: Namespace.ID
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @ViewBuilder func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 18.0, *), !systemReduceMotion, !appReduceMotion {
            content.matchedTransitionSource(id: id, in: namespace)
        } else { content }
        #else
        content
        #endif
    }
}
private struct VEKAIDZoomDestination<ID: Hashable>: ViewModifier {
    let id: ID
    let namespace: Namespace.ID
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @ViewBuilder func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 18.0, *), !systemReduceMotion, !appReduceMotion {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else { content }
        #else
        content
        #endif
    }
}
extension View {
    func vekaidZoomSource<ID: Hashable>(_ id: ID, in namespace: Namespace.ID) -> some View {
        modifier(VEKAIDZoomSource(id: id, namespace: namespace))
    }
    func vekaidZoomDestination<ID: Hashable>(_ id: ID, in namespace: Namespace.ID) -> some View {
        modifier(VEKAIDZoomDestination(id: id, namespace: namespace))
    }
}

/// A compact, full-width interactive module with no photograph required.
struct NativeUXRoute: View {
    let title: String
    let icon: String
    var detail: String? = nil
    var prominent = false
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.vekaidLargerTouchTargets) private var enlarged

    var body: some View {
        let contrast = systemContrast == .increased || appContrast
        HStack(spacing: 11) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(prominent ? VEKAIDTheme.onPaper : VEKAIDTheme.accessibleAccent)
                .frame(width: 26, height: 26)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if let detail {
                    Text(detail).font(.subheadline)
                        .foregroundStyle(prominent ? VEKAIDTheme.onPaper : VEKAIDTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(prominent ? VEKAIDTheme.onPaper : VEKAIDTheme.accessibleAccent)
                .accessibilityHidden(true)
        }
        .foregroundStyle(prominent ? VEKAIDTheme.onPaper : VEKAIDTheme.ink)
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: NativeTouchTargets.minimum(54, enlarged: enlarged), alignment: .leading)
        .background {
            let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
            shape.fill(prominent ? VEKAIDTheme.selectedSurface : (contrast ? VEKAIDTheme.surface : Color.clear))
            if contrast { shape.strokeBorder(prominent ? VEKAIDTheme.onPaper : VEKAIDTheme.ink, lineWidth: 1) }
        }
        .overlay(alignment: .bottom) {
            if !prominent { NativeHorizontalHairline() }
        }
        .contentShape(RoundedRectangle(cornerRadius: 20))
        .vekaidScrollReveal()
    }
}

struct NativeProductGroup<Content: View>: View {
    let title: String
    private let content: Content
    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NativeProductGrid<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var type
    private let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        // These are short, primary navigation groups, not a long collection.
        // Eager layout keeps off-screen actions in the accessibility tree after
        // scrolling to the learner profile; large text receives a full-width row.
        let layout = type.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        layout { content }
    }
}

/// Full tile is the target, with no overlapping gestures or fake values.
struct NativeProductTile: View {
    let title: String
    let icon: String
    var detail: String? = nil
    var prominent = false
    @Environment(\.vekaidLargerTouchTargets) private var enlarged
    @Environment(\.vekaidIncreasedContrast) private var highContrast
    @Environment(\.colorSchemeContrast) private var systemContrast

    var body: some View {
        HStack(alignment: .center, spacing: prominent ? 14 : 9) {
            Image(systemName: icon)
                .font(prominent ? .title2.weight(.medium) : .body.weight(.medium))
                .foregroundStyle(prominent ? (highContrast || systemContrast == .increased ? VEKAIDTheme.onPaper : VEKAIDTheme.accessibleAccent) : VEKAIDTheme.muted)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(prominent ? .body.weight(.semibold) : .subheadline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if let detail {
                    Text(detail).font(.subheadline)
                        .foregroundStyle(prominent ? (highContrast || systemContrast == .increased ? VEKAIDTheme.onPaper : VEKAIDTheme.accessibleAccent) : VEKAIDTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: prominent ? "arrow.forward" : "chevron.forward")
                .font(prominent ? .body.weight(.semibold) : .caption.weight(.semibold))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, prominent ? 16 : 12)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity,
               minHeight: NativeTouchTargets.minimum(prominent ? 56 : 64, enlarged: enlarged),
               alignment: .leading)
        .foregroundStyle(prominent && (highContrast || systemContrast == .increased) ? VEKAIDTheme.onPaper : VEKAIDTheme.ink)
        .background(prominent ? (highContrast || systemContrast == .increased ? VEKAIDTheme.paper : VEKAIDTheme.primaryAction)
                               : VEKAIDTheme.surface,
                    in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            if prominent || highContrast || systemContrast == .increased {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(highContrast || systemContrast == .increased ? (prominent ? VEKAIDTheme.onPaper : VEKAIDTheme.metallicHighlight) : VEKAIDTheme.accessibleAccent.opacity(0.65))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
    }
}

/// Explicit horizontal separator: independent of the parent's HStack axis.
private struct NativeHorizontalHairline: View {
    @Environment(\.displayScale) private var displayScale
    var body: some View {
        Rectangle()
            .fill(VEKAIDTheme.ink.opacity(0.13))
            .frame(height: 1 / max(displayScale, 1))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Compact navigation tool for Work and Academy. The row label remains independently readable.
struct NativeProductRoute: View {
    let title: String
    let icon: String
    var detail: String? = nil
    @Environment(\.vekaidLargerTouchTargets) private var enlarged
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon).font(.body.weight(.medium))
                .foregroundStyle(VEKAIDTheme.accentSecondary)
                .frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).fixedSize(horizontal: false, vertical: true)
                if let detail { Text(detail).font(.subheadline).foregroundStyle(VEKAIDTheme.muted).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
                .foregroundStyle(VEKAIDTheme.muted)
                .accessibilityHidden(true)
        }
        .foregroundStyle(VEKAIDTheme.ink)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minHeight: NativeTouchTargets.minimum(48, enlarged: enlarged))
        .overlay(alignment: .bottom) { NativeHorizontalHairline() }
        .contentShape(Rectangle())
        .vekaidScrollReveal()
    }
}



/// Shared native design primitives. Actions remain real Buttons and NavigationLinks.
struct NativeUXPanel<Content: View>: View {
    let title: String
    var icon: String? = nil
    var emphasized = false
    var concentricFields = false
    @ViewBuilder let content: () -> Content
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var opaque
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .center, spacing: 10) {
                if let icon {
                    Image(systemName: icon)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(VEKAIDTheme.accessibleAccent)
                        .frame(width: 26, height: 26)
                        .accessibilityHidden(true)
                }
                Text(title).font(.headline.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .vekaidConcentricContainer(radius: VEKAIDNestedGeometry.missionPanelRadius, enabled: concentricFields)
        .background {
            let shape = RoundedRectangle(cornerRadius: VEKAIDNestedGeometry.missionPanelRadius, style: .continuous)
            if emphasized && !opaque && systemContrast != .increased && !appContrast {
                VEKAIDOpticalCardSurface(raised: true).clipShape(shape)
            } else {
                VEKAIDOpticalCardSurface().clipShape(shape)
            }
            shape.strokeBorder(VEKAIDTheme.metallicHighlight.opacity(systemContrast == .increased || appContrast ? 1 : 0.22))
        }
    }
}

struct NativeUXChip: View {
    let title: String
    let selected: Bool
    var icon: String? = nil
    var glassNamespace: Namespace.ID? = nil
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var highContrast

    var body: some View {
        styled
            .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private var label: some View {
        HStack(spacing: 6) {
            if selected { Image(systemName: "checkmark").imageScale(.small).accessibilityHidden(true) }
            if let icon { Image(systemName: icon).accessibilityHidden(true) }
            Text(title).font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 44)
    }

    @ViewBuilder private var styled: some View {
        #if compiler(>=6.2) && os(iOS)
        if #available(iOS 26.0, *), !opaque, !highContrast, systemContrast != .increased {
            let material = selected ? Glass.regular.tint(VEKAIDTheme.glassTint) : Glass.regular
            let reduced = systemReduceMotion || appReduceMotion
            let surface = label.foregroundStyle(Color.primary)
                .glassEffect(reduced ? material : material.interactive(), in: Capsule())
            if let glassNamespace, !reduced {
                surface.glassEffectID(title, in: glassNamespace)
            } else {
                surface
            }
        } else { legacy }
        #else
        legacy
        #endif
    }

    private var legacy: some View {
        label.foregroundStyle(selected ? VEKAIDTheme.onPaper : VEKAIDTheme.ink)
            .background(selected ? VEKAIDTheme.paper : VEKAIDTheme.surfaceRaised, in: Capsule())
    }
}

/// A native, touch-scrollable selector. Selection is the sole source of truth;
/// focus and scroll settle on the same item, with a non-moving accessibility path.
struct NativeAnchoredFilterBar<Item: Hashable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.dynamicTypeSize) private var type
    @Namespace private var glassNamespace
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }

    var body: some View {
        if type.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                Picker(selection: $selection) {
                    ForEach(items, id: \.self) { item in Text(title(item)).tag(item) }
                } label: { Text(title(selection)) }
                .pickerStyle(.menu)
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(items, id: \.self) { item in chip(item) }
                }
            }
        } else {
            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) {
                    VEKAIDGlassGroup {
                        HStack(spacing: 8) {
                            ForEach(items, id: \.self) { item in chip(item).id(item) }
                        }
                    }
                    .padding(.vertical, 7)
                }
                .onChange(of: selection) { item in
                    withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.88)) {
                        reader.scrollTo(item, anchor: .center)
                    }
                }
                .onAppear { reader.scrollTo(selection, anchor: .center) }
            }
        }
    }

    private func chip(_ item: Item) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.88)) {
                selection = item
            }
        } label: {
            NativeUXChip(title: title(item), selected: selection == item, glassNamespace: glassNamespace)
        }
        .buttonStyle(NativeEditorialPressStyle())
    }
}

/// A real persisted count, never an animated synthetic progress estimate.
struct NativeUXCount: View {
    let value: Int
    let total: Int
    let locale: Locale
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    private var label: String {
        NativeLocalizedCount.isolated(value, locale: locale) + " / " + NativeLocalizedCount.isolated(total, locale: locale)
    }
    var body: some View {
        Group {
            if #available(iOS 17.0, macOS 14.0, *), !systemReduceMotion && !appReduceMotion {
                Text(verbatim: label).contentTransition(.numericText())
            } else {
                Text(verbatim: label)
            }
        }
        .monospacedDigit()
        .animation(systemReduceMotion || appReduceMotion ? nil : .easeInOut(duration: 0.22), value: value)
        .accessibilityValue(Text(verbatim: label))
    }
}

enum NativeUXText {
    static func undo(_ locale: String) -> String {
        ["fr":"Annuler", "en":"Undo", "ar":"تراجع", "de":"Rückgängig", "es":"Deshacer",
         "hi":"पूर्ववत करें", "id":"Urungkan", "it":"Annulla", "ja":"元に戻す", "ko":"실행 취소",
         "nl":"Ongedaan maken", "pt":"Desfazer", "ru":"Отменить", "tr":"Geri al",
         "vi":"Hoàn tác", "zh-Hans":"撤销"][locale] ?? "Undo"
    }
    static func all(_ locale: String) -> String {
        ["fr":"Tout", "en":"All", "ar":"الكل", "de":"Alle", "es":"Todo", "hi":"सभी",
         "id":"Semua", "it":"Tutti", "ja":"すべて", "ko":"전체", "nl":"Alles", "pt":"Tudo",
         "ru":"Все", "tr":"Tümü", "vi":"Tất cả", "zh-Hans":"全部"][locale] ?? "All"
    }
}
