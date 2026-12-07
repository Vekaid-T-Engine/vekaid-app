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
    static let rowFill = Color(white: 0.068)
    static let rowFillContrast = Color(white: 0.12)
    static let hairline = Color.white.opacity(0.11)
    static let hairlineContrast = Color.white.opacity(0.5)
    static let dockHeight: CGFloat = 64
    static let dockBottomGap: CGFloat = 6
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
    var intensity: Double = 1

    private var still: Bool { systemReduceMotion || appReduceMotion || phase != .active }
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
                    .stroke(.white, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .frame(width: ring, height: ring)
                    .rotationEffect(.degrees(start))
                Circle()
                    .fill(.white)
                    .frame(width: 7, height: 7)
                    .offset(x: ring / 2)
                    .rotationEffect(.degrees(start + VEKAIDOrbitMotion.arcLength * 360))
                    .shadow(color: .white.opacity(0.6), radius: 4)
                VEKAIDMark()
                    .stroke(highContrast ? AnyShapeStyle(Color.white) : AnyShapeStyle(VEKAIDMark.silver),
                            style: StrokeStyle(lineWidth: max(2, side * 0.16 * 18 / 160), lineCap: .round, lineJoin: .round))
                    .frame(width: side * 0.16, height: side * 0.16)
                orbitWord("SKILLS").offset(y: -side * 0.5 + 8)
                orbitWord("LAB").offset(y: side * 0.5 - 8)
                orbitWord("FLOW").offset(x: -side * 0.5 + 18)
                orbitWord("CODE").offset(x: side * 0.5 - 18)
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
        Text(verbatim: text.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(3.2)
            .foregroundStyle(VEKAIDTheme.ink.opacity(0.86))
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
            VEKAIDBrandRow(kicker: kicker, hairlineOpacity: contrast ? 0.6 : 0.24)
            Text(summary)
                .font(.title3.weight(.light))
                .foregroundStyle(VEKAIDTheme.ink.opacity(contrast ? 1 : 0.86))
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
            .font(.caption.weight(.semibold))
            .tracking(VEKAIDSignature.labelTracking(for: title))
            .textCase(.uppercase)
    }
}

/// Large, light, tightly tracked headline like the Web hero. Scales with Dynamic Type.
struct VEKAIDHeadline: View {
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 44
    let text: String

    init(text: String) {
        self.text = text
    }
    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .light))
            .tracking(-1.1)
            .foregroundStyle(VEKAIDTheme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Lists

/// A `List` restyled as graphite cards over the VEKAID atmosphere. Rows, sections,
/// identifiers and behaviour are the caller's, unchanged.
struct VEKAIDSignatureList<Content: View>: View {
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        List {
            Group { content }
                .listRowBackground(highContrast ? VEKAIDSignature.rowFillContrast : VEKAIDSignature.rowFill)
                .listRowSeparatorTint(highContrast ? VEKAIDSignature.hairlineContrast : VEKAIDSignature.hairline)
        }
        .scrollContentBackground(.hidden)
        .background { VEKAIDSignatureBackdrop() }
    }
}

/// `Form` with the same graphite rows, hairlines and backdrop as `VEKAIDSignatureList`.
struct VEKAIDSignatureForm<Content: View>: View {
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        Form {
            Group { content }
                .listRowBackground(highContrast ? VEKAIDSignature.rowFillContrast : VEKAIDSignature.rowFill)
                .listRowSeparatorTint(highContrast ? VEKAIDSignature.hairlineContrast : VEKAIDSignature.hairline)
        }
        .scrollContentBackground(.hidden)
        .background { VEKAIDSignatureBackdrop() }
    }
}

/// Atmosphere plus a soft dot wave behind the large title.
struct VEKAIDSignatureBackdrop: View {
    var body: some View {
        ZStack(alignment: .top) {
            VEKAIDAtmosphere()
            VEKAIDDotField(intensity: 0.55)
                .frame(height: 300)
                .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
                .ignoresSafeArea(edges: .top)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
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

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? VEKAIDMotionTokens.pressScale : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(reduceMotion ? nil : VEKAIDMotionTokens.press, value: configuration.isPressed)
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

struct VEKAIDDockItem<ID: Hashable>: Identifiable {
    let id: ID
    let title: String
    let systemImage: String
    let identifier: String
}

/// Floating dock replacing the system tab bar (which stays underneath, hidden, so each
/// tab keeps its own navigation and scroll state). Re-selecting a tab calls `onReselect`.
struct VEKAIDDock<ID: Hashable>: View {
    let items: [VEKAIDDockItem<ID>]
    @Binding var selection: ID
    var onReselect: (ID) -> Void = { _ in }
    @Namespace private var pill
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    private var highContrast: Bool { systemContrast == .increased || appContrast }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        HStack(spacing: 2) {
            ForEach(items) { item in
                dockButton(item)
            }
        }
        .padding(5)
        .frame(height: VEKAIDSignature.dockHeight)
        .background {
            if highContrast || reduceTransparency {
                shape.fill(Color(white: 0.08))
            } else {
                shape.fill(.ultraThinMaterial)
                    .overlay(shape.fill(Color(white: 0.07).opacity(0.72)))
            }
        }
        .overlay {
            shape.strokeBorder(Color.white.opacity(highContrast ? 0.6 : 0.16), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .contentShape(shape)
        .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
        .padding(.horizontal, 12)
        .padding(.bottom, VEKAIDSignature.dockBottomGap)
        .accessibilityElement(children: .contain)
    }

    private func dockButton(_ item: VEKAIDDockItem<ID>) -> some View {
        let selected = item.id == selection
        return Button {
            if selected {
                onReselect(item.id)
            } else {
                #if canImport(UIKit)
                UISelectionFeedbackGenerator().selectionChanged()
                #endif
                withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.82)) {
                    selection = item.id
                }
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: item.systemImage)
                    .font(.system(size: 17, weight: selected ? .semibold : .regular))
                    .symbolVariant(selected ? .fill : .none)
                    .accessibilityHidden(true)
                Text(item.title)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .foregroundStyle(selected ? VEKAIDTheme.ink : VEKAIDTheme.muted)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .fill(Color.white.opacity(highContrast ? 0.3 : 0.13))
                        .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .strokeBorder(Color.white.opacity(highContrast ? 0.7 : 0.12), lineWidth: 1))
                        .matchedGeometryEffect(id: "vekaid.dock.pill", in: pill)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(VEKAIDDockButtonStyle(reduceMotion: reduceMotion))
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityIdentifier(item.identifier)
        .accessibilityShowsLargeContentViewer {
            Label(item.title, systemImage: item.systemImage)
        }
    }
}

extension View {
    /// Applied to each tab's NavigationStack: hides the system tab bar and reserves the dock's space.
    /// iOS 17+: a bottom content margin, which flows through the environment to every scroll view of
    /// the stack, pushed screens included (a safe-area inset on the stack does not reach them).
    @ViewBuilder
    func vekaidDockHost() -> some View {
        if #available(iOS 17.0, *) {
            self
                .toolbar(.hidden, for: .tabBar)
                .contentMargins(.bottom, VEKAIDSignature.dockReservedSpace, for: .scrollContent)
        } else {
            self
                .toolbar(.hidden, for: .tabBar)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    Color.clear
                        .frame(height: VEKAIDSignature.dockReservedSpace)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
        }
    }
}

// MARK: - Navigation bar typography

#if canImport(UIKit)
/// Condensed bold titles (the Web's "Work / Learn / Veille" headings) on transparent bars.
enum VEKAIDNavigationAppearance {
    private static var installed = false

    static func install() {
        guard !installed else { return }
        installed = true
        let large = UIFontMetrics(forTextStyle: .largeTitle)
            .scaledFont(for: UIFont.systemFont(ofSize: 36, weight: .bold, width: .condensed))
        let inline = UIFontMetrics(forTextStyle: .headline)
            .scaledFont(for: UIFont.systemFont(ofSize: 17, weight: .semibold, width: .condensed))
        let ink = UIColor(white: 0.98, alpha: 1)
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        scrolled.backgroundColor = UIColor(white: 0.02, alpha: 0.55)
        scrolled.shadowColor = UIColor(white: 1, alpha: 0.08)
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
