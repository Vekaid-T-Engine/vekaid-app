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
                if !opaque && !type.isAccessibilitySize { Spacer(minLength: 118) }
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
                            Image("ApprovedSpiral", bundle: .module).resizable().scaledToFill()
                                .frame(width: proxy.size.width, height: proxy.size.height).clipped()
                        }
                        LinearGradient(colors: [.clear, .black.opacity(0.88)], startPoint: .top, endPoint: .bottom)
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
        .buttonStyle(.plain)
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
                Image(asset, bundle: .module)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
                    .saturation(0.82)
            }
            .frame(height: height)
            .clipped()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}

/// One photographic entry point; text always has its own opaque, readable surface.
struct NativeEditorialFeature: View {
    let title: String
    let asset: String
    var subtitle: String? = nil
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.vekaidLargerTouchTargets) private var enlarged

    var body: some View {
        HStack(spacing: 0) {
            if !type.isAccessibilitySize && !reduceTransparency && contrast != .increased && !appContrast {
                NativeEditorialPhoto(asset: asset, height: 100)
                    .frame(width: 104)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline.weight(.semibold))
                    .foregroundStyle(VEKAIDTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle {
                    Text(subtitle).font(.caption)
                        .foregroundStyle(VEKAIDTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            Spacer(minLength: 0)
            Image(systemName: "arrow.forward")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(VEKAIDTheme.accessibleAccent)
                .padding(.trailing, 14)
                .accessibilityHidden(true)
        }
        .frame(minHeight: NativeTouchTargets.minimum(56, enlarged: enlarged))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VEKAIDTheme.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .contentShape(RoundedRectangle(cornerRadius: 18))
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

