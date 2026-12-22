import SwiftUI

/// The app's own silver V is the signature. One elevated, branded data surface rather than
/// a generic greeting or decorative radar. Search and profile are quiet, real destinations.
struct NativeMissionHero<Status: View>: View {
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.vekaidLargerTouchTargets) private var enlarged

    let title: String
    let searchLabel: String
    let profileLabel: String
    let onSearch: () -> Void
    let onProfile: () -> Void
    @ViewBuilder let status: () -> Status

    private var opaque: Bool { reduceTransparency || systemContrast == .increased || appContrast }
    private var contrast: Bool { systemContrast == .increased || appContrast }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if type.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 6) {
                    brand
                    utilities
                }
            } else {
                HStack(spacing: 10) {
                    brand
                    Spacer(minLength: 4)
                    utilities
                }
            }
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(VEKAIDTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native-product-home")
                status()
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { signatureSurface }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native-home-brand-card")
        }
    }

    private var brand: some View {
        HStack(spacing: 8) {
            VEKAIDMark()
                .stroke(VEKAIDMark.silver, style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                .frame(width: 29, height: 29)
                .accessibilityHidden(true)
            Text(verbatim: "VEKAID")
                .font(.title2.weight(.semibold))
                .tracking(1.7)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(VEKAIDTheme.ink)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("native-home-brand")
    }

    private var utilities: some View {
        HStack(spacing: 2) {
            utility("magnifyingglass", title: searchLabel, action: onSearch)
                .accessibilityIdentifier("native-hero-search")
                .keyboardShortcut("k", modifiers: .command)
            utility("person.crop.circle", title: profileLabel, action: onProfile)
                .accessibilityIdentifier("native-hero-profile")
        }
    }

    private func utility(_ icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title3.weight(.medium))
                .foregroundStyle(VEKAIDTheme.ink)
                .frame(minWidth: NativeTouchTargets.minimum(44, enlarged: enlarged),
                       minHeight: NativeTouchTargets.minimum(44, enlarged: enlarged))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
    }

    private var signatureSurface: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return ZStack(alignment: .trailing) {
            shape.fill(VEKAIDTheme.surfaceRaised)
            if !opaque {
                // A quiet silver/blue reflection from the real V; no animation, extra
                // image, fake data, or full-screen glow. Upper trailing keeps text clear.
                VEKAIDMark()
                    .stroke(VEKAIDTheme.accentSecondary.opacity(0.55),
                            style: StrokeStyle(lineWidth: 22, lineCap: .round, lineJoin: .round))
                    .frame(width: 200, height: 200)
                    .rotationEffect(.degrees(-11))
                    .blur(radius: 16)
                    .offset(x: 24, y: -45)
                shape.fill(.ultraThinMaterial)
                shape.fill(VEKAIDTheme.surfaceRaised.opacity(0.54))
            }
            shape.strokeBorder(VEKAIDTheme.metallicHighlight.opacity(contrast ? 1 : 0.26),
                               lineWidth: contrast ? 1.5 : 1)
        }
        .clipShape(shape)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
