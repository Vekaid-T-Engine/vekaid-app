import Foundation
import SwiftUI

/// The radar is VEKAID's visual signature, not simulated telemetry.
struct NativeMissionHero<Status: View>: View {
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    let title: String
    let searchLabel: String
    let onSearch: () -> Void
    @ViewBuilder let status: () -> Status

    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    private var decorate: Bool { contrast != .increased && !reduceTransparency }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            brand
            Text(title)
                .font(.largeTitle.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
            status().font(.subheadline.monospacedDigit())
                .foregroundStyle(VEKAIDTheme.muted)
            searchButton.padding(.top, 5)
            if decorate && !type.isAccessibilitySize {
                Group {
                    if reduceMotion || phase != .active {
                        VEKAIDOrbit()
                    } else {
                        TimelineView(.animation(minimumInterval: 1.0 / 24)) { now in
                            let angle = now.date.timeIntervalSinceReferenceDate
                                .truncatingRemainder(dividingBy: 22) * 2 * Double.pi / 22
                            VEKAIDOrbit(sweep: 0.5 - 0.5 * cos(angle))
                        }
                    }
                }
                .frame(height: 198)
                .frame(maxWidth: .infinity)
                .background { MissionSignalField().padding(.horizontal, -12) }
            }
        }
        .foregroundStyle(VEKAIDTheme.ink)
    }

    private var brand: some View {
        HStack(spacing: 10) {
            VEKAIDMark()
                .stroke(.white, style: StrokeStyle(lineWidth: 22 * 18 / 160, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22)
            Text(verbatim: "VEKAID").font(.caption.weight(.semibold)).tracking(5)
            Rectangle().fill(.white.opacity(decorate ? 0.24 : 0.60)).frame(height: 1)
        }
        .accessibilityHidden(true)
    }

    private var searchButton: some View {
        Button(action: onSearch) {
            HStack(spacing: 11) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                Text(searchLabel).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "arrow.forward.up.right").font(.caption.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background { RoundedRectangle(cornerRadius: 16).fill(.white.opacity(decorate ? 0.09 : 0.15)) }
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(.white.opacity(decorate ? 0.23 : 0.58))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .accessibilityIdentifier("native-hero-search")
    }
}

/// A static dot field echoing the web's background, independent of orbit animation.
private struct MissionSignalField: View {
    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            for row in 0..<18 {
                for column in 0..<36 {
                    let u = Double(column) / 35
                    let v = Double(row) / 17
                    let wave = sin(u * 7.5 + v * 3.2) * (0.04 + 0.06 * v)
                    let envelope = sin(Double.pi * v) * (1 - min(1, abs(u - 0.5) * 1.75))
                    let radius: CGFloat = (row + column * 3).isMultiple(of: 9) ? 1.15 : 0.62
                    let x = CGFloat(u) * size.width
                    let y = CGFloat(v + wave) * size.height
                    let dot = CGRect(x: x - radius, y: y - radius,
                                     width: 2 * radius, height: 2 * radius)
                    context.fill(Path(ellipseIn: dot),
                                 with: .color(.white.opacity(max(0, envelope) * 0.37)))
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
