import SwiftUI

/// Editorial home: recognizable Vek artwork above the real next action.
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
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    Text(title)
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(VEKAIDTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native-product-home")
                    Spacer(minLength: 0)
                    if !type.isAccessibilitySize && !opaque {
                        NativeVekCompanion(standalone: true)
                            .frame(width: 108, height: 103)
                    }
                }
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
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return shape.fill(VEKAIDTheme.surfaceRaised)
            .overlay {
                shape.strokeBorder(VEKAIDTheme.metallicHighlight.opacity(contrast ? 1 : 0.22),
                                   lineWidth: contrast ? 1.5 : 1)
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

/// A real, previously produced VEKAID 3D asset. Decorative, never behind text.
struct NativeTitaniumArtwork: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var settled = false
    var body: some View {
        if !reduceTransparency && systemContrast != .increased && !appContrast {
            Image("TitaniumRibbon", bundle: .module)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .blendMode(.screen)
                .scaleEffect(settled || systemReduceMotion || appReduceMotion ? 1 : 0.95)
                .opacity(settled || systemReduceMotion || appReduceMotion ? 1 : 0.65)
                .onAppear {
                    withAnimation(systemReduceMotion || appReduceMotion ? nil : .easeOut(duration: 0.6)) {
                        settled = true
                    }
                }
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
    }
}

/// A more tangible, editorial navigation tile, used only for the two main Home destinations.
struct NativeEditorialTile: View {
    let title: String
    let icon: String
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.vekaidLargerTouchTargets) private var enlarged

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if !type.isAccessibilitySize {
                    ZStack {
                        RoundedRectangle(cornerRadius: 17)
                            .fill(VEKAIDTheme.surfaceRaised)
                        Image(systemName: icon)
                            .font(.system(size: 32, weight: .light))
                            .foregroundStyle(VEKAIDTheme.liquidSilver)
                    }
                    .frame(width: 60, height: 60)
                    .accessibilityHidden(true)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.forward")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(VEKAIDTheme.accessibleAccent)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(VEKAIDTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: NativeTouchTargets.minimum(114, enlarged: enlarged), alignment: .leading)
        .background(VEKAIDTheme.surface, in: RoundedRectangle(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(VEKAIDTheme.metallicHighlight.opacity(contrast == .increased || appContrast || reduceTransparency ? 1 : 0.18))
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
        .contentShape(RoundedRectangle(cornerRadius: 24))
    }
}

struct NativeEditorialPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed && !systemReduceMotion && !appReduceMotion ? 0.97 : 1)
            .animation(systemReduceMotion || appReduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.78),
                       value: configuration.isPressed)
    }
}
