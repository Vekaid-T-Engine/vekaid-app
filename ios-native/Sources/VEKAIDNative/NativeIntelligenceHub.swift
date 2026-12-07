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
        ScrollView {
            VStack(alignment: .leading, spacing: VEKAIDTheme.sectionGap) {
                VEKAIDPanel {
                    VStack(alignment: .leading, spacing: 9) {
                        row(.briefing, title: language.text(.dailyBriefing), icon: "newspaper",
                            subtitle: language.text(.briefingProvenance))
                        if let reading = previewReading, let first = reading.edition.items.first {
                            Divider()
                            let item = first.localized(language.identifier)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(verbatim: item.title).font(.subheadline.weight(.semibold))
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
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text(systems)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    VEKAIDPanel {
                        VStack(spacing: 0) {
                            row(.live, title: "Live Intelligence", icon: "antenna.radiowaves.left.and.right")
                            Divider()
                            row(.code, title: "Code Intelligence", icon: "chevron.left.forwardslash.chevron.right")
                            Divider()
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
            }
            .padding(VEKAIDTheme.pageInset)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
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
                    .foregroundStyle(VEKAIDTheme.muted)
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
