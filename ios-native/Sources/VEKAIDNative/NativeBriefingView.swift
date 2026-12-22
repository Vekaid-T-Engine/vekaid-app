import Foundation

#if canImport(SwiftUI)
import SwiftUI

struct NativeBriefingView: View {
    @Environment(\.locale) private var locale
    @State private var reader = NativeBriefingRepository()
    @State private var reading: NativeBriefingRead?
    @State private var checkedAt: Date?
    @State private var failures: [NativeBriefingSource: NativeBriefingFailure] = [:]
    @State private var cacheWriteFailed = false
    @State private var refreshing = false
    @State private var checkRevision = 0

    private var language: String { NativeBriefingEdition.locale(locale.identifier) }

    var body: some View {
        VEKAIDSignatureList {
            Section {
                status
                Button {
                    checkRevision += 1
                } label: {
                    Label(text("Recharger"), systemImage: "arrow.clockwise")
                }
                .disabled(refreshing)
                if refreshing { ProgressView(text("Vérification des mises à jour…")) }
            }
            if let reading {
                Section {
                    ForEach(Array(reading.edition.items.enumerated()), id: \.offset) { position, article in
                        let content = article.localized(language)
                        NavigationLink {
                            NativeBriefingDetail(article: article, content: content, linkLabel: text("Source"),
                                                 controlLanguage: language)
                        } label: {
                            VStack(alignment: .leading, spacing: 7) {
                                Text(verbatim: content.category).font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text(verbatim: content.title)
                                    .font(position == 0 ? .title2.weight(.semibold) : .headline)
                                    .fixedSize(horizontal: false, vertical: true)
                                if position == 0 {
                                    Text(verbatim: content.summary)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(4)
                                }
                                Text(verbatim: article.source + " · " + article.date)
                                    .font(.caption).foregroundStyle(.secondary)
                                if content.language != language {
                                    // Build 26 review: the body was in French under another interface
                                    // language. Say so; never imply a translation that does not exist.
                                    Label(text("Article en français : traduction non disponible"), systemImage: "globe")
                                        .font(.caption).foregroundStyle(.secondary)
                                        .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
                                        .accessibilityIdentifier("native-briefing-original-language")
                                }
                            }
                            .padding(.vertical, position == 0 ? 14 : 7)
                            .environment(\.layoutDirection, content.language == "ar" ? .rightToLeft : .leftToRight)
                            .accessibilityElement(children: .combine)
                        }
                    }
                } header: {
                    Text(text("Veille · Actualités mondiales"))
                }
            } else if checkedAt != nil && !refreshing {
                Text(text("Première édition en attente")).foregroundStyle(.secondary)
            } else {
                // Indeterminate skeleton: no invented articles or percentage. Cached content
                // stays visible during refresh; the existing progress label remains accessible.
                Section {
                    ForEach(0..<3, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 9) {
                            RoundedRectangle(cornerRadius: 4).frame(width: 76, height: 10)
                            RoundedRectangle(cornerRadius: 4).frame(height: 17)
                            RoundedRectangle(cornerRadius: 4).frame(width: 132, height: 10)
                        }
                        .foregroundStyle(Color.secondary.opacity(0.25))
                        .padding(.vertical, 7)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                    }
                }
                .accessibilityHidden(true)
            }
        }
        .navigationTitle(text("Veille"))
        .scrollContentBackground(.hidden)
        .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
        .task(id: checkRevision) {
            if reading == nil { reading = await reader.offline() }
            await refresh()
        }
        .refreshable { await refresh() }
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let reading {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: reading.edition.isCurrent(now: context.date) ? "checkmark.circle" : "clock")
                            .accessibilityHidden(true)
                        Text(text(reading.edition.isCurrent(now: context.date) ? freshness(reading.location) : "Édition ancienne"))
                            .font(.headline)
                    }
                }
                LabeledContent(text("Édition du")) {
                    Text(reading.edition.generatedAt.formatted(.dateTime.year().month().day().hour().minute().locale(locale)))
                }
                LabeledContent(text("Source"), value: reading.source.label)
                if reading.location == .bundle {
                    Text(text("Édition intégrée à l’application · briefing-live 34dbf3d"))
                        .font(.caption).foregroundStyle(.secondary)
                } else if reading.location != .network {
                    Text(text("Copie locale")).font(.caption).foregroundStyle(.secondary)
                }
            }
            if let checkedAt {
                Text(text("Dernière vérification"))
                    .font(.caption).foregroundStyle(.secondary)
                Text(checkedAt.formatted(.dateTime.year().month().day().hour().minute().locale(locale)))
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(NativeBriefingSource.allCases, id: \.self) { source in
                if let failure = failures[source] {
                    Text(source.label + " · " + failureMessage(failure))
                        .font(.caption)
                }
            }
            if cacheWriteFailed { Text(text("Édition validée, mais la copie locale n’a pas pu être enregistrée.")).font(.caption) }
        }
        .padding(.vertical, 8)
    }

    private func freshness(_ location: NativeBriefingLocation) -> String {
        location == .network ? "Synchronisée" : "Copie locale"
    }

    private func failureMessage(_ reason: NativeBriefingFailure) -> String {
        NativeBriefingLabels.failure(reason, language: language)
    }

    private func text(_ key: String) -> String { NativeBriefingLabels.lookup(key, language: language) }

    @MainActor private func refresh() async {
        guard !refreshing else { return }
        refreshing = true
        defer { refreshing = false }
        do {
            let update = try await reader.refresh()
            reading = update.reading
            checkedAt = update.checkedAt
            failures = update.failures
            cacheWriteFailed = update.cacheWriteFailed
        } catch { /* Cancellation leaves the last validated state unchanged. */ }
    }
}

private struct NativeBriefingDetail: View {
    let article: NativeBriefingArticle
    let content: NativeBriefingContent
    let linkLabel: String
    let controlLanguage: String
    @AppStorage(NativeReadingMode.preferenceKey) private var simplifiedReading = false
    @Environment(\.vekaidIncreasedContrast) private var increasedContrast
    #if os(iOS) && canImport(AVFoundation)
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var speech = NativeBriefingSpeechPlayer()
    #endif

    var body: some View {
        List {
            Section {
                Text(verbatim: content.title).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Text(verbatim: content.category + " · " + article.source + " · " + article.date)
                    .font(.subheadline).foregroundStyle(.secondary)
                if content.language != controlLanguage {
                    Label(NativeBriefingLabels.lookup("Article en français : traduction non disponible", language: controlLanguage),
                          systemImage: "globe")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .environment(\.locale, Locale(identifier: controlLanguage))
                        .environment(\.layoutDirection, controlLanguage == "ar" ? .rightToLeft : .leftToRight)
                }
                #if os(iOS) && canImport(AVFoundation)
                if speech.isPlaying || speech.availableVoice(for: content.language) != nil {
                    Button {
                        if speech.isPlaying { speech.stop() } else { speech.play(content) }
                    } label: {
                        Label(NativeBriefingSpeech.title(controlLanguage, stopping: speech.isPlaying),
                              systemImage: speech.isPlaying ? "stop.fill" : "speaker.wave.2")
                            .frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("briefing-read-aloud")
                }
                #endif
                readingText(content.summary)
            }
            ForEach(Array(content.sections.enumerated()), id: \.offset) { _, section in
                Section {
                    readingText(section.body)
                } header: {
                    Text(verbatim: section.heading).accessibilityAddTraits(.isHeader)
                }
            }
            Section {
                Link(destination: article.url) {
                    Label(article.url.host ?? linkLabel, systemImage: "arrow.up.right.square")
                }
            } header: {
                Text(verbatim: linkLabel)
            }
        }
        .scrollContentBackground(simplifiedReading ? .hidden : .automatic)
        .background { if simplifiedReading { Color(white: increasedContrast ? 0 : 0.071) } }
        .navigationBarTitleDisplayMode(.inline)
        #if os(iOS) && canImport(AVFoundation)
        .onDisappear { speech.stop() }
        .onChange(of: scenePhase) { phase in
            if phase != .active { speech.stop() }
        }
        #endif
        .environment(\.locale, Locale(identifier: content.language))
        .environment(\.layoutDirection, content.language == "ar" ? .rightToLeft : .leftToRight)
    }

    private func readingText(_ value: String) -> some View {
        Text(verbatim: value)
            .lineSpacing(NativeReadingMode.lineSpacing(simplifiedReading))
            .textSelection(.enabled)
            .listRowBackground(simplifiedReading ? Color(white: increasedContrast ? 0 : 0.071) : nil)
    }
}

#endif

enum NativeBriefingLabels {
    private static let data: [String: [String: String]] = {
        guard let url = Bundle.module.url(forResource: "briefing-labels", withExtension: "json"),
              let raw = try? Data(contentsOf: url),
              let lookup = try? JSONDecoder().decode([String: [String: String]].self, from: raw) else { return [:] }
        return lookup
    }()

    static func lookup(_ key: String, language: String) -> String { data[language]?[key] ?? key }

    static func failure(_ reason: NativeBriefingFailure, language: String) -> String {
        let key: String
        switch reason {
        case .rateLimited: key = "Limite GitHub atteinte."
        case .malformed, .oversized: key = "Édition invalide ou trop volumineuse ; la dernière édition valide est conservée."
        case .deniedOrigin: key = "Adresse ou redirection refusée."
        case .connection: key = "Connexion indisponible."
        case .unexpectedHTTP, .cache: key = "Édition indisponible."
        }
        return lookup(key, language: language)
    }
}
