import SwiftUI

/// Editorial home: feature photography and a real learning entry point.
struct NativeMissionHero<Status: View>: View {
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.vekaidLargerTouchTargets) private var enlarged

    let title: String
    let context: String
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
            Text(context)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(VEKAIDTheme.ink)
                .accessibilityAddTraits(.isHeader)
            if !type.isAccessibilitySize {
                Text(Date.now, format: .dateTime.weekday(.wide).day().month())
                    .font(.subheadline)
                    .foregroundStyle(VEKAIDTheme.muted)
            }
            VStack(alignment: .leading, spacing: 10) {
                if !opaque && !type.isAccessibilitySize { Spacer(minLength: 72) }
                Text(title)
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(VEKAIDTheme.paper)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native-product-home")
                status()
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    VEKAIDTheme.Palette.graphite.color
                    if !opaque && !type.isAccessibilitySize {
                        GeometryReader { proxy in
                            NativeImmersiveImage(asset: "ApprovedSpiral")
                                .frame(width: proxy.size.width, height: proxy.size.height).clipped()
                        }
                        LinearGradient(colors: [.clear, .black.opacity(0.90)], startPoint: .top, endPoint: .bottom)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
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
        .buttonStyle(NativeEditorialPressStyle())
        .accessibilityLabel(Text(title))
    }

    private var signatureSurface: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return shape.fill(VEKAIDTheme.surfaceRaised)
            .overlay {
                shape.strokeBorder(VEKAIDTheme.metallicHighlight.opacity(contrast ? 1 : 0.22),
                                   lineWidth: contrast ? 1.5 : 1)
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

/// Bundled documentary photography, with a consistent neutral grade and no remote loading.
struct NativeEditorialPhoto: View {
    let asset: String
    let height: CGFloat
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        if !reduceTransparency && contrast != .increased && !appContrast && !type.isAccessibilitySize {
            GeometryReader { proxy in
                NativeImmersiveImage(asset: asset)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }
            .frame(height: height)
            .clipped()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}

/// Native photographic motion is local to the image. No timers, video or network.
/// The scroll effect is bounded; older devices retain the finite entrance only.
private struct NativeImmersiveImage: View {
    let asset: String
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var settled = false
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }

    var body: some View {
        GeometryReader { proxy in
            movingImage
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.85)) { settled = true }
        }
        .onDisappear { settled = false }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var image: some View {
        Image(asset, bundle: .module)
            .resizable()
            .scaledToFill()
            .saturation(0.82)
            .scaleEffect(reduceMotion || settled ? 1 : 1.18)
            .opacity(reduceMotion || settled ? 1 : 0.65)
    }

    @ViewBuilder private var movingImage: some View {
        if #available(iOS 17.0, *), !reduceMotion {
            image.visualEffect { effect, geometry in
                let limit = min(24, geometry.size.height * 0.08)
                let travel = min(limit, max(-limit, geometry.frame(in: .scrollView).minY * 0.13))
                return effect.scaleEffect(1.20).offset(y: travel)
            }
        } else {
            image
        }
    }
}

/// A photographic route with an integrated scrim, rather than a thumbnail glued to a flat row.
struct NativeEditorialFeature: View {
    let title: String
    let asset: String
    var subtitle: String? = nil
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.vekaidLargerTouchTargets) private var enlarged

    private var photographic: Bool {
        !type.isAccessibilitySize && !reduceTransparency && contrast != .increased && !appContrast
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline.weight(.semibold))
                    .foregroundStyle(photographic ? VEKAIDTheme.paper : VEKAIDTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle {
                    Text(subtitle).font(.caption)
                        .foregroundStyle(photographic ? VEKAIDTheme.Palette.mutedText.color : VEKAIDTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "arrow.up.forward")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(photographic ? VEKAIDTheme.Palette.titaniumBright.color : VEKAIDTheme.accessibleAccent)
                .frame(width: 38, height: 38)
                .background(.black.opacity(photographic ? 0.48 : 0), in: Circle())
                .accessibilityHidden(true)
        }
        .padding(16)
        .frame(minHeight: NativeTouchTargets.minimum(photographic ? 128 : 56, enlarged: enlarged), alignment: .bottom)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                VEKAIDTheme.surfaceRaised
                if photographic {
                    NativeImmersiveImage(asset: asset)
                    LinearGradient(colors: [.black.opacity(0.13), .black.opacity(0.94)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

enum NativeEditorialCopy {
    static func headline(_ language: NativeShellLocale) -> String {
        let copy = [
            "fr": "Apprendre. Avancer.", "en": "Learn. Move forward.",
            "ar": "تعلّم. تقدّم.", "de": "Lernen. Weiterkommen.",
            "es": "Aprende. Avanza.", "hi": "सीखें। आगे बढ़ें।",
            "id": "Belajar. Melangkah maju.", "it": "Impara. Vai avanti.",
            "ja": "学ぶ。前へ進む。", "ko": "배우고, 나아가세요.",
            "nl": "Leer. Ga vooruit.", "pt": "Aprende. Avança.",
            "ru": "Учись. Двигайся вперёд.", "tr": "Öğren. İlerle.",
            "vi": "Học hỏi. Tiến bước.", "zh-Hans": "学习。前进。"
        ]
        return copy[language.identifier] ?? "Learn. Move forward."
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

