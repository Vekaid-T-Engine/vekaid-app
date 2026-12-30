import SwiftUI

enum NativeIntelligenceRoute: String, Hashable {
    case briefing, live, guardian, ecosystem, github, claude, availability, security, code, workshop
}

struct NativeIntelligenceHub: View {
    let language: NativeShellLocale
    @Binding var snapshot: NativeGitHubSnapshot?
    let openCyberAcademy: () -> Void
    @Environment(\.vekaidLargerTouchTargets) private var largerTouchTargets
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false
    @AppStorage(NativeAccounts.storageKey(NativeLearnerProfile.storageKey)) private var storedProfile = ""
    @Namespace private var intelMotion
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
                if let profile = NativeLearnerProfile.stored(storedProfile) {
                    switch profile {
                    case .technician, .itPro: liveRoute
                    case .developer: codeRoute
                    case .cyberSwitch:
                        Button(action: openCyberAcademy) {
                            NativeProductRoute(title: language.identifier == "fr" ? "Cybersécurité dans Academy" : "Cybersecurity in Academy",
                                               icon: "shield", detail: language.identifier == "fr" ? "Ouvrir les leçons et exercices" : "Open lessons and exercises")
                        }.buttonStyle(NativeEditorialPressStyle())
                            .accessibilityIdentifier("intel-cyber-academy")
                    case .student, .beginner: EmptyView()
                    }
                }
                Text(NativeCodeRuleBook.text("Comprends l’actualité et le code, puis explore les sources techniques à ton rythme.", "Understand tech news and code, then explore technical sources at your own pace.", locale: language.identifier))
                    .font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                 VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 9) {
                        NativeEditorialPhoto(asset: "ApprovedCity", height: 190)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        Text(language.text(.dailyBriefing))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(VEKAIDTheme.metallicHighlight)
                            .accessibilityAddTraits(.isHeader)
                        if let reading = previewReading, let first = reading.edition.items.first {
                            let item = first.localized(language.identifier)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(verbatim: item.title).font(.title2.weight(.semibold))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .environment(\.layoutDirection, item.language == "ar" ? .rightToLeft : .leftToRight)
                                Text(verbatim: first.displaySource + " · " + first.date).font(.caption)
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
                        NavigationLink {
                            NativeBriefingView()
                                .vekaidZoomDestination("intel-briefing", in: intelMotion)
                        } label: {
                            NativeUXRoute(title: language.text(.readBriefing), icon: "newspaper", prominent: true)
                                .vekaidZoomSource("intel-briefing", in: intelMotion)
                        }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("intelligence-route-briefing")
                        NavigationLink {
                            NativeBriefingView(focus: .dot)
                        } label: {
                            NativeProductRoute(title: language.identifier == "fr" ? "Veille IA & technologies" : "AI & technology watch", icon: "sparkles",
                                               detail: language.identifier == "fr" ? "IA, agents, développement, cloud et innovations" : "AI, agents, development, cloud and innovation")
                        }.buttonStyle(NativeEditorialPressStyle())
                            .accessibilityIdentifier("intelligence-route-dot")
                        NavigationLink {
                            NativeBriefingView(focus: .ai)
                        } label: {
                            NativeProductRoute(title: language.identifier == "fr" ? "Actualités IA" : "AI news", icon: "brain",
                                               detail: language.identifier == "fr" ? "Modèles, outils et recherche publiés" : "Published models, tools and research")
                        }.buttonStyle(NativeEditorialPressStyle())
                            .accessibilityIdentifier("intelligence-route-ai")
                    }
                }
                .padding(.vertical, 4)
                VStack(spacing: 0) {
                    if NativeLearnerProfile.stored(storedProfile) == .developer || NativeLearnerProfile.stored(storedProfile) == .student {
                        codeRoute
                        Divider()
                        liveRoute
                    } else {
                        liveRoute
                        Divider()
                        codeRoute
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text(systems)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    VStack(spacing: 0) {
                            row(.workshop, title: NativeLegacyWorkshopView.title(language), icon: "archivebox", subtitle: language.identifier == "fr" ? "Exercices, revues de code et carnet de projets" : "Exercises, code reviews and project journal")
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

        .navigationTitle(language.text(.intel))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: NativeIntelligenceRoute.self) { route in
            // A stale navigation path must never expose an internal destination.
            if NativeInternalSpace.allows(route, internalSpace: internalSpace) { destination(route) }
            else { unavailableRoute }
        }
    }

    private var unavailableRoute: some View {
        Label(language.identifier == "fr" ? "Cette section est indisponible dans cet espace." : "This section is unavailable in this space.", systemImage: "lock")
            .padding()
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

    private var liveRoute: some View {
        row(.live, title: "Live Intelligence", icon: "antenna.radiowaves.left.and.right",
            subtitle: language.identifier == "fr" ? "Suivre les ressources de ton ordinateur en direct" : "Monitor your computer resources live")
    }

    private var codeRoute: some View {
        row(.code, title: "Code Intelligence", icon: "chevron.left.forwardslash.chevron.right",
            subtitle: language.identifier == "fr" ? "Comprendre et analyser ton code localement" : "Understand and analyze your code locally")
    }

    private func row(_ route: NativeIntelligenceRoute, title: String, icon: String, subtitle: String? = nil, tile: Bool = false) -> some View {
        NavigationLink {
            if NativeInternalSpace.allows(route, internalSpace: internalSpace) {
                destination(route)
                    .vekaidZoomDestination(route, in: intelMotion)
            } else { unavailableRoute }
        } label: {
            if tile {
                NativeEditorialFeature(title: title, asset: route == .live ? "ApprovedServers" : "ApprovedKeyboard", icon: icon, height: 124)
                    .vekaidZoomSource(route, in: intelMotion)
            } else {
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
            .padding(12)
            .frame(minHeight: NativeTouchTargets.minimum(54, enlarged: largerTouchTargets))
            .background(VEKAIDTheme.surface, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(Rectangle())
            .vekaidZoomSource(route, in: intelMotion)
            }
        }
        .buttonStyle(NativeEditorialPressStyle())
        .accessibilityIdentifier("intelligence-route-\(route.rawValue)")
    }
}

