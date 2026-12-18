import Foundation
import SwiftUI

/// The radar is VEKAID's visual signature, not simulated telemetry.
struct NativeMissionHero<Status: View>: View {
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    private var highContrast: Bool { systemContrast == .increased || appContrast }
    let title: String
    let searchLabel: String
    let onSearch: () -> Void
    @ViewBuilder let status: () -> Status

    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    private var decorate: Bool { !highContrast && !reduceTransparency }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            brand
            if decorate && !type.isAccessibilitySize {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: 12) {
                        VEKAIDHeadline(text: title)
                        Spacer(minLength: 0)
                        orbit.frame(width: 92, height: 92)
                    }
                    VEKAIDHeadline(text: title)
                }
            } else {
                VEKAIDHeadline(text: title)
            }
            searchButton
            status()
                .font(.subheadline)
                .foregroundStyle(VEKAIDTheme.muted)
        }
        .foregroundStyle(VEKAIDTheme.ink)
        .background(alignment: .top) {
            if decorate {
                VEKAIDDotField(intensity: 0.35)
                    .frame(height: 200)
                    .mask(LinearGradient(colors: [.black, .clear],
                                         startPoint: .top, endPoint: .bottom))
                    .allowsHitTesting(false)
            }
        }
    }

    // One sweep every 14 s, like the Web radar; a still frame with Reduce Motion or in background.
    @ViewBuilder private var orbit: some View {
        if reduceMotion || phase != .active {
            VEKAIDSignatureOrbit()
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { now in
                VEKAIDSignatureOrbit(phase: VEKAIDOrbitMotion.phase(at: now.date.timeIntervalSinceReferenceDate))
            }
        }
    }

    private var brand: some View {
        HStack(spacing: 10) {
            VEKAIDMark()
                .stroke(VEKAIDMark.silver, style: StrokeStyle(lineWidth: 22 * 18 / 160, lineCap: .round, lineJoin: .round))
                .frame(width: 22, height: 22)
            VEKAIDKicker(text: "VEKAID")
            Spacer(minLength: 0)
        }
        .accessibilityHidden(true)
    }

    private var searchButton: some View {
        Button(action: onSearch) {
            HStack(spacing: 11) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                Text(searchLabel).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.caption.weight(.semibold))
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
        .keyboardShortcut("k", modifiers: .command)
    }
}
