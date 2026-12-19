import SwiftUI

enum NativeIntelligenceRoute: String, Hashable {
    case briefing, live, guardian, ecosystem, github, claude, availability, security, code, workshop
}

struct NativeIntelligenceHub: View {
    let language: NativeShellLocale
    @Binding var snapshot: NativeGitHubSnapshot?
    @Environment(\.vekaidLargerTouchTargets) private var largerTouchTargets
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false
    @State private var previewReader = NativeBriefingRepository()
    @State private var previewReading: NativeBriefingRead?


    private var systems: String {
        let copy = [
            "fr": "Sources et systèmes", "en": "Sources and systems", "ar": "المصادر والأنظمة",
            "de": "Quellen und Systeme", "es": "Fuentes y sistemas", "hi": "स्रोत और प्रणालियाँ",
            "id": "Sumber dan sistem", "it": "Fonti e sistemi", "ja": "情報源とシステム",
            "ko": "출처 및 시스템", "nl": "Bronnen en systemen", "pt": "Fontes e sistemas",
            "ru": "Источники и системы", "tr": "Kaynaklar ve sistemler",
            "vi": "Nguồn và hệ thống", "zh-Hans": "来源与系统"
        ]
        return copy[language.identifier] ?? "Sources and systems"
    }

    var body: some View {
        NativeProductCanvas {
            #if DEBUG
            Text(verbatim: "DEBUG · PREVIEW 02")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(VEKAIDTheme.muted)
                .accessibilityIdentifier("native-preview-update-proof")
            #endif
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 9) {
                        Text(language.text(.dailyBriefing))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(VEKAIDTheme.accentSecondary)
                            .accessibilityAddTraits(.isHeader)
                        if let reading = previewReading, let first = reading.edition.items.first {
                            let item = first.localized(language.identifier)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(verbatim: item.title).font(.title2.weight(.semibold))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .environment(\.layoutDirection, item.language == "ar" ? .rightToLeft : .leftToRight)
                                Text(verbatim: first.source + " · " + first.date).font(.caption)
                                    .foregroundStyle(VEKAIDTheme.muted)
                                TimelineView(.periodic(from: .now, by: 60)) { context in
                                    let freshness = reading.edition.isCurrent(now: context.date)
                                        ? "Copie locale" : "Édition ancienne"
                                    let label = NativeBriefingLabels.lookup(freshness, language: language.identifier)
                                    let date = reading.edition.generatedAt.formatted(
                                        .dateTime.day().month().year().locale(language.locale))
                                    Text(verbatim: label + " · " + date)
                                        .font(.caption).foregroundStyle(VEKAIDTheme.muted)
                                }
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("native-briefing-offline-preview")
                        } else {
                            Text(language.text(.briefingProvenance))
                                .font(.subheadline)
                                .foregroundStyle(VEKAIDTheme.muted)
                        }
                        NavigationLink(value: NativeIntelligenceRoute.briefing) {
                            NativeProductTile(title: language.text(.readBriefing), icon: "newspaper", prominent: true)
                        }.buttonStyle(.plain).accessibilityIdentifier("intelligence-route-briefing")
                    }
                }
                .padding(16)
                .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 20))
                NativeProductGrid {
                    NavigationLink(value: NativeIntelligenceRoute.live) {
                        NativeProductTile(title: "Live Intelligence", icon: "antenna.radiowaves.left.and.right")
                    }.buttonStyle(.plain).accessibilityIdentifier("intelligence-route-live")
                    NavigationLink(value: NativeIntelligenceRoute.code) {
                        NativeProductTile(title: "Code Intelligence", icon: "chevron.left.forwardslash.chevron.right")
                    }.buttonStyle(.plain).accessibilityIdentifier("intelligence-route-code")
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text(systems)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    VStack(spacing: 0) {
                            row(.workshop, title: NativeLegacyWorkshopView.title(language), icon: "archivebox")
                            if NativeInternalSpace.isOn(internalSpace) {
                                // Perimeters B and C: VEKAID team tools and the owner's own projects.
                                Divider()
                                row(.guardian, title: "VEKAID Guardian", icon: "checkmark.shield")
                                Divider()
                                row(.security, title: NativeSecurityEvidenceView.title(language), icon: "shield")
                                Divider()
                                row(.ecosystem, title: language.text(.projectsAndAgents), icon: "square.grid.2x2")
                                Divider()
                                row(.github, title: "GitHub", icon: "point.3.connected.trianglepath.dotted")
                                Divider()
                                row(.claude, title: "Claude", icon: "doc.text.magnifyingglass")
                                Divider()
                                row(.availability, title: NativeManualAvailabilityCopy.text(.title, language),
                                    icon: "clock.badge.questionmark")
                            }
                    }
                }
        }
        // Preview only the validated bundled or cached edition. The full view owns refresh.
        .task {
            let reading = await previewReader.offline()
            guard !Task.isCancelled else { return }
            previewReading = reading
        }
        .background { VEKAIDSignatureBackdrop() }
        .navigationTitle(language.text(.intel))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: NativeIntelligenceRoute.self) { route in
            // Defence in depth: an internal route pushed in the commercial app shows nothing.
            if NativeInternalSpace.allows(route, internalSpace: internalSpace) { destination(route) }
        }
    }

    @ViewBuilder private func destination(_ route: NativeIntelligenceRoute) -> some View {
            switch route {
            case .briefing: NativeBriefingView()
            case .live: NativeLiveView()
            case .guardian: GuardianAuditsView(language: language)
            case .security: NativeSecurityEvidenceView(language: language)
            case .code: NativeCodeIntelligenceView(language: language)
            case .workshop: NativeLegacyWorkshopView(language: language)
            case .ecosystem: NativeEcosystemView(language: language)
            case .github: NativeGitHubSnapshotView(language: language, snapshot: $snapshot)
            case .claude: NativeClaudeObservationsView(language: language)
            case .availability: NativeManualAvailabilityView(language: language)
            }
    }

    private func row(_ route: NativeIntelligenceRoute, title: String, icon: String, subtitle: String? = nil) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title3)
                    .frame(width: 32)
                    .foregroundStyle(VEKAIDTheme.accentSecondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text(title).font(.headline)
                    if let subtitle {
                        Text(subtitle).font(.subheadline)
                            .foregroundStyle(VEKAIDTheme.muted)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(VEKAIDTheme.muted)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: NativeTouchTargets.minimum(48, enlarged: largerTouchTargets))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("intelligence-route-\(route.rawValue)")
    }
}
