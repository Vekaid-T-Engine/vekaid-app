import Foundation
import CryptoKit

#if canImport(SwiftUI)
import SwiftUI
#if os(iOS) && canImport(AVFoundation)
import AVFoundation
#endif

struct NativeBriefingView: View {
    @State private var historyOwner = NativeAccountLoadToken()
    private static let readingActions: [String: (String, String)] = [
        "fr": ("Marquer comme lu", "Marquer comme non lu"),
        "en": ("Mark as read", "Mark as unread"),
        "de": ("Als gelesen markieren", "Als ungelesen markieren"),
        "es": ("Marcar como leído", "Marcar como no leído"),
        "it": ("Segna come letto", "Segna come non letto"),
        "pt": ("Marcar como lido", "Marcar como não lido"),
        "nl": ("Markeren als gelezen", "Markeren als ongelezen"),
        "ar": ("تحديد كمقروء", "تحديد كغير مقروء"),
        "hi": ("पढ़ा हुआ चिह्नित करें", "अपठित चिह्नित करें"),
        "ru": ("Отметить как прочитанное", "Отметить как непрочитанное"),
        "ja": ("既読にする", "未読にする"),
        "ko": ("읽음으로 표시", "읽지 않음으로 표시"),
        "tr": ("Okundu olarak işaretle", "Okunmadı olarak işaretle"),
        "vi": ("Đánh dấu đã đọc", "Đánh dấu chưa đọc"),
        "id": ("Tandai sudah dibaca", "Tandai belum dibaca"),
        "zh-Hans": ("标为已读", "标为未读"),
    ]

    @State private var unreadFirst = false
    private static let listActions: [String: (String, String)] = [
        "fr": ("Non lus en premier", "Partager les sources affichées"),
        "en": ("Unread first", "Share visible sources"),
        "de": ("Ungelesene zuerst", "Angezeigte Quellen teilen"),
        "es": ("No leídos primero", "Compartir fuentes visibles"),
        "it": ("Prima i non letti", "Condividi le fonti visualizzate"),
        "pt": ("Não lidos primeiro", "Partilhar fontes visíveis"),
        "nl": ("Ongelezen eerst", "Getoonde bronnen delen"),
        "ar": ("غير المقروء أولًا", "مشاركة المصادر المعروضة"),
        "hi": ("पहले अपठित लेख", "दिखाए गए स्रोत साझा करें"),
        "ru": ("Сначала непрочитанные", "Поделиться показанными источниками"),
        "ja": ("未読を先に表示", "表示中の出典を共有"),
        "ko": ("읽지 않은 기사 먼저", "표시된 출처 공유"),
        "tr": ("Önce okunmayanlar", "Görüntülenen kaynakları paylaş"),
        "vi": ("Ưu tiên bài chưa đọc", "Chia sẻ các nguồn đang hiển thị"),
        "id": ("Dahulukan yang belum dibaca", "Bagikan sumber yang ditampilkan"),
        "zh-Hans": ("未读优先", "分享当前显示的来源"),
    ]

    private func sourceList(_ articles: [NativeBriefingArticle]) -> String {
        var seen = Set<URL>()
        return articles.compactMap { article -> String? in
            guard seen.insert(article.url).inserted else { return nil }
            return article.localized(language).title + "\n" + article.displaySource + " · " + article.date
                + "\n" + article.url.absoluteString
        }.joined(separator: "\n\n")
    }

    private func readingAction(isRead: Bool) -> String {
        let labels = Self.readingActions[language] ?? Self.readingActions["en"]!
        return isRead ? labels.1 : labels.0
    }

    private func toggleReading(_ url: URL) {
        guard historyOwner.matchesCurrent() else { return }
        let value = NativeBriefingReadHistory.contains(url, in: readHistory)
            ? NativeBriefingReadHistory.unmark(url, in: readHistory)
            : NativeBriefingReadHistory.mark(url, in: readHistory)
        if let value { readHistory = value }
    }
    enum Focus: String, CaseIterable { case all, dot, ai, technology }
    @Environment(\.locale) private var locale
    @Environment(\.scenePhase) private var briefingScenePhase
    @State private var reader = NativeBriefingRepository()
    @State private var reading: NativeBriefingRead?
    @State private var checkedAt: Date?
    @State private var publication: NativeBriefingPublication?
    @State private var failures: [NativeBriefingSource: NativeBriefingFailure] = [:]
    @State private var cacheWriteFailed = false
    @State private var refreshing = false
    @State private var checkRevision = 0
    @State private var showSourceDetails = false
    @State private var showRefreshRequest = false
    @State private var alternateDomains = false
    @State private var chosenHost: String?
    private static let illustrationLabels = [
        "fr": "Photo d’illustration",
        "en": "Illustrative photo",
        "de": "Symbolfoto",
        "es": "Imagen ilustrativa",
        "it": "Foto illustrativa",
        "pt": "Foto ilustrativa",
        "nl": "Illustratieve foto",
        "ar": "صورة توضيحية",
        "hi": "प्रतीकात्मक तस्वीर",
        "ru": "Иллюстративное фото",
        "ja": "イメージ写真",
        "ko": "이해를 돕기 위한 사진",
        "tr": "Temsili fotoğraf",
        "vi": "Ảnh minh họa",
        "id": "Foto ilustrasi",
        "zh-Hans": "示意照片",
    ]
    @State private var selectedCategory: String?
    @State private var personalOnly = true
    @AppStorage(NativeAccounts.storageKey(NativeBriefingReadHistory.key)) private var readHistory = Data()
    @State private var focus: Focus
    @State private var history: [NativeBriefingRead] = []
    @State private var archiveDate: Date?
    @State private var query = ""
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false
    @AppStorage private var learner: String
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.interestKey)) private var interest = ""

    init(focus: Focus = .all) {
        _focus = State(initialValue: focus)
        _learner = AppStorage(wrappedValue: "", NativeAccounts.storageKey(NativeLearnerProfile.storageKey))
    }

    private var displayed: NativeBriefingRead? {
        history.first { $0.edition.generatedAt == archiveDate } ?? reading
    }

    private var profile: NativeLearnerProfile? { NativeLearnerProfile.stored(learner) }

    private var priorities: Set<String> {
        let profiles: [NativeLearnerProfile: Set<String>] = [
            .beginner: ["Informatique", "Intelligence artificielle", "IA"],
            .student: ["Recherche", "Opportunités", "Données"],
            .technician: ["Réseaux", "Systèmes", "Infrastructures"],
            .developer: ["Développement", "Apple", "Android", "Agents"],
            .itPro: ["DevOps", "DevSecOps", "Cloud", "Systèmes", "Réseaux", "Infrastructures"],
            .cyberSwitch: ["Cybersécurité", "DevSecOps"]
        ]
        let interests: [String: Set<String>] = [
            "ai": ["IA", "Intelligence artificielle", "Agents"],
            "security": ["Cybersécurité", "DevSecOps"],
            "dev": ["Développement", "Apple", "Android"],
            "systems": ["Réseaux", "Systèmes", "Cloud", "DevOps", "Infrastructures"],
            "cloud": ["Cloud", "DevOps", "DevSecOps", "Infrastructures"],
            "data": ["Données", "Recherche"],
            "mobile": ["Apple", "Android", "Développement"]
        ]
        return (profile.flatMap { profiles[$0] } ?? []).union(interests[interest] ?? [])
    }

    private static let compositionLabels = [
        "fr": ["Nouveautés","Reprises","Nouveautés Dot","Domaines web","Alterner les domaines web"],
        "en": ["New stories","Carried over","New from Dot","Web domains","Alternate web domains"],
        "de": ["Neue Beiträge","Übernommen","Neu von Dot","Webdomains","Webdomains abwechseln"],
        "es": ["Nuevas noticias","Recuperadas","Nuevas de Dot","Dominios web","Alternar dominios web"],
        "it": ["Nuove notizie","Riprese","Novità da Dot","Domini web","Alterna domini web"],
        "pt": ["Novas notícias","Mantidas","Novas da Dot","Domínios web","Alternar domínios da web"],
        "nl": ["Nieuwe artikelen","Overgenomen","Nieuw van Dot","Webdomeinen","Webdomeinen afwisselen"],
        "ar": ["أخبار جديدة","من إصدار سابق","جديد Dot","نطاقات الويب","التناوب بين نطاقات الويب"],
        "hi": ["नई खबरें","पिछले अंक से","Dot से नई खबरें","वेब डोमेन","वेब डोमेन बारी-बारी से दिखाएँ"],
        "ru": ["Новые материалы","Из прошлых выпусков","Новое от Dot","Веб-домены","Чередовать домены сайтов"],
        "ja": ["新着記事","前号からの再掲","Dot の新着","ウェブドメイン","ドメインを交互に表示"],
        "ko": ["새 기사","이전 호 기사","Dot 신규 기사","웹 도메인","웹 도메인 번갈아 표시"],
        "tr": ["Yeni haberler","Önceki sayıdan","Dot’tan yeni haberler","Web alan adları","Web alan adlarını sırayla göster"],
        "vi": ["Tin mới","Tin từ bản trước","Tin mới từ Dot","Tên miền","Luân phiên tên miền"],
        "id": ["Berita baru","Dari edisi sebelumnya","Berita baru dari Dot","Domain web","Tampilkan domain web bergantian"],
        "zh-Hans": ["新增报道","沿用报道","Dot 新增报道","网站域名","交替显示不同域名的报道"],
    ]

    private func editionDetails(_ edition: NativeBriefingEdition) -> some View {
        let labels = Self.compositionLabels[language] ?? Self.compositionLabels["en"]!
        let hosts = Dictionary(grouping: edition.items.compactMap { $0.url.host?.lowercased() }, by: { $0 })
        let ordered = hosts.keys.sorted { a, b in
            let lhs = hosts[a]?.count ?? 0
            let rhs = hosts[b]?.count ?? 0
            return lhs == rhs ? a < b : lhs > rhs
        }
        let count = { (value: Int) in NativeLocalizedCount.isolated(value, locale: Locale(identifier: language)) }
        return VStack(alignment: .leading, spacing: 6) {
            if let counts = edition.compositionCounts {
                LabeledContent(labels[0], value: count(counts.fresh))
                LabeledContent(labels[1], value: count(counts.carried))
                if let selected = counts.freshDot {
                    LabeledContent(labels[2], value: count(selected))
                }
            }
            if let chosenHost {
                Button { self.chosenHost = nil } label: {
                    Label(chosenHost, systemImage: "xmark.circle")
                }.accessibilityLabel(NativeReleaseQualityCopy.text(.clearFilters, language) + " · " + chosenHost)
            } else if hosts.count > 1 {
                Toggle(labels[4], isOn: $alternateDomains)
                    .accessibilityIdentifier("briefing-alternate-domains")
            }
            DisclosureGroup(labels[3] + " · " + count(hosts.count)) {
                ForEach(ordered, id: \.self) { host in
                    Button {
                        chosenHost = chosenHost == host ? nil : host
                        selectedCategory = nil
                    } label: {
                        HStack {
                            Text(verbatim: host).multilineTextAlignment(.leading)
                            Spacer()
                            Text(count(hosts[host]?.count ?? 0))
                            if chosenHost == host { Image(systemName: "checkmark") }
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }.buttonStyle(.borderless)
                    .accessibilityAddTraits(chosenHost == host ? .isSelected : [])
                }
            }
        }.font(.footnote).accessibilityIdentifier("briefing-edition-composition")
    }

    private func matchesFocus(_ item: NativeBriefingArticle) -> Bool {
        switch focus {
        case .all: return true // Priority topics are ranked, not hidden; the complete edition remains accessible.
        case .technology:
            return item.isAI || ["Développement", "Agents", "Apple", "Android", "DevOps", "DevSecOps",
                                 "Systèmes", "Cloud", "Infrastructures", "Réseaux", "Informatique",
                                 "Cybersécurité", "Données", "Technologie", "Technologies"].contains(item.category)
        case .dot: return item.isDot
        case .ai: return item.isAI
        }
    }

    private func entries(_ edition: NativeBriefingEdition) -> [(offset: Int, element: NativeBriefingArticle)] {
        let priorities = self.priorities
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let result = edition.items.enumerated().filter { _, item in
            guard matchesFocus(item) else { return false }
            if focus == .all, let chosenHost, item.url.host?.lowercased() != chosenHost { return false }
            let content = item.localized(language)
            guard selectedCategory == nil || content.category == selectedCategory else { return false }
            return term.isEmpty || ([content.title, content.summary, item.source, item.title, content.category, item.url.host ?? ""] + content.sections.flatMap { [$0.heading, $0.body] })
                .contains { $0.localizedStandardContains(term) }
        }
        let personalized = personalOnly && focus == .all && selectedCategory == nil && term.isEmpty
        guard personalized || (alternateDomains && focus == .all) else { return result }
        // Keep stable article offsets for navigation. Each topic gets a turn before repeats.
        let preferred = result.filter { priorities.contains($0.element.category) }
        let other = result.filter { !priorities.contains($0.element.category) }
        typealias Entry = (offset: Int, element: NativeBriefingArticle)
        func interleave(_ input: [Entry], by key: (NativeBriefingArticle) -> String) -> [Entry] {
            var pending = input
            var ranked: [Entry] = []
            while !pending.isEmpty {
                var seen = Set<String>()
                var deferred: [Entry] = []
                for entry in pending {
                    if seen.insert(key(entry.element)).inserted { ranked.append(entry) }
                    else { deferred.append(entry) }
                }
                pending = deferred
            }
            return ranked
        }
        let ordered = personalized ? interleave(preferred + other, by: { $0.category }) : result
        guard alternateDomains else { return ordered }
        return interleave(ordered) { $0.url.host?.lowercased() ?? $0.source }
    }

    private func cover(for article: NativeBriefingArticle?) -> String {
        switch article?.category {
        case "Réseaux", "Cloud", "DevOps", "Systèmes", "Infrastructures", "Cybersécurité": return "EditorialServer"
        case "Développement", "Agents", "IA", "Intelligence artificielle", "Apple", "Android": return "ApprovedKeyboard"
        case "Recherche", "Données", "Sciences", "Science", "Santé", "Médecine": return "EditorialLearning"
        case "Opportunités", "Formation": return "ApprovedStudent"
        case "Économie", "Géopolitique", "International", "Monde": return "ApprovedCity"
        case "DevSecOps", "Informatique": return "ApprovedServers"
        default: return profile?.briefingEditorialAsset ?? "ApprovedCity"
        }
    }

    @Namespace private var articleMotion
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion

    private var language: String { NativeBriefingEdition.locale(locale.identifier) }

    var body: some View {
        NativeProductCanvas {
            VStack(alignment: .leading, spacing: 10) {
                if !history.isEmpty {
                    Picker(selection: $archiveDate) {
                        Text(text("Dernière édition")).tag(Date?.none)
                        ForEach(history, id: \.edition.generatedAt) { entry in
                            Text(entry.edition.generatedAt.formatted(.dateTime.year().month().day().hour().minute().locale(locale)))
                                .tag(Optional(entry.edition.generatedAt))
                        }
                    } label: { Label(text("Archives"), systemImage: "archivebox") }
                    .pickerStyle(.menu)
                    .frame(minHeight: 48)
                    .onChange(of: archiveDate) { _ in selectedCategory = nil; chosenHost = nil }
                }
                status
                Button {
                    NativeProductMetrics().record(.briefingRefreshRequested)
                    checkRevision += 1
                } label: {
                    HStack {
                        if refreshing { ProgressView().accessibilityHidden(true) }
                        else { Image(systemName: "arrow.clockwise").accessibilityHidden(true) }
                        Text(refreshing ? text("Vérification des mises à jour…") : text("Recharger"))
                        Spacer(minLength: 0)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                .vekaidSystemAction(emphasis: .quiet)
                .disabled(refreshing)
                .accessibilityIdentifier("native-briefing-reload")
                if NativeInternalSpace.isOn(internalSpace) && reading?.edition.isCurrent(now: Date()) != true {
                    Button { showRefreshRequest = true } label: {
                        Label(NativeBriefingCopy.text(.requestUpdate, language), systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .vekaidSystemAction(emphasis: .primary)
                    .accessibilityIdentifier("native-briefing-request")
                    Text(NativeBriefingCopy.text(.requestUpdateHint, language))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 4)
            if let reading = displayed {
                NativeProductGroup(text("Veille · Actualités mondiales")) {
                    Picker(NativeBriefingCopy.text(.feed, language), selection: $focus) {
                        Text(NativeBriefingCopy.text(.all, language)).tag(Focus.all)
                        Text(NativeBriefingCopy.text(.aiTech, language)).tag(Focus.technology)
                        Text(verbatim: "Dot").tag(Focus.dot)
                        Text(NativeBriefingCopy.text(.ai, language)).tag(Focus.ai)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: focus) { _ in selectedCategory = nil; chosenHost = nil }
                    .accessibilityIdentifier("native-briefing-source-filter")
                    if focus == .technology {
                        Text(NativeBriefingCopy.text(.specialistWatch, language))
                            .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                    }
                    if focus == .all && !priorities.isEmpty {
                        Toggle(NativeBriefingCopy.text(.prioritizeTopics, language), isOn: $personalOnly)
                            .onChange(of: personalOnly) { _ in selectedCategory = nil }
                            .onChange(of: learner) { _ in selectedCategory = nil }
                            .onChange(of: interest) { _ in selectedCategory = nil }
                            .accessibilityIdentifier("native-briefing-personal-filter")
                    }
                    let scoped = reading.edition.items.filter { item in
                        matchesFocus(item) && (focus != .all || chosenHost == nil || item.url.host?.lowercased() == chosenHost)
                    }
                    let categories = Array(Set(scoped.map { $0.localized(language).category })).sorted()
                    if categories.count > 1 {
                        NativeAnchoredFilterBar(items: [nil as String?] + categories.map { Optional($0) },
                                                selection: $selectedCategory) { category in
                            category ?? NativeUXText.all(language)
                        }
                        .accessibilityIdentifier("native-briefing-category-filter")
                    }
                    let matches = self.entries(reading.edition)
                    let readURLs = NativeBriefingReadHistory.readURLs(matches.map { $0.element.url }, in: readHistory)
                    let pending = matches.filter { !readURLs.contains($0.element.url) }
                    let entries = unreadFirst ? pending + matches.filter { readURLs.contains($0.element.url) } : matches
                    if entries.isEmpty {
                        Text(focus == .technology && scoped.isEmpty
                             ? NativeBriefingCopy.text(.emptyWatch, language)
                             : (AcademyNativeLabels.text("Aucun résultat", locale: language) ?? "No results"))
                            .foregroundStyle(.secondary)
                    }
                    let published = reading.edition.verifiedArticleCount
                    if reading.edition.isPartialEdition {
                        Text(NativeBriefingCopy.partialEdition(published, total: 15, language))
                            .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                            .accessibilityIdentifier("native-briefing-edition-count")
                    } else {
                        Label(NativeBriefingCopy.published(published, language), systemImage: "checkmark.circle")
                            .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                            .accessibilityIdentifier("native-briefing-edition-count")
                    }
                    if focus == .all { editionDetails(reading.edition) }
                    let dotCount = scoped.filter(\.isDot).count
                    if focus == .dot || focus == .all {
                        Label("Dot · " + NativeBriefingCopy.published(dotCount, language), systemImage: "person.crop.circle")
                            .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                            .accessibilityIdentifier("native-briefing-dot-count")
                    }
                    let actions = Self.listActions[language] ?? Self.listActions["en"]!
                    Label(NativeBriefingCopy.unreadStories(pending.count, language), systemImage: "envelope.badge")
                        .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                    if entries.count > 1 {
                        Toggle(actions.0, isOn: $unreadFirst)
                            .accessibilityIdentifier("briefing-unread-first")
                        ShareLink(item: sourceList(entries.map { $0.element })) {
                            Label(actions.1, systemImage: "square.and.arrow.up")
                        }
                        .accessibilityIdentifier("briefing-share-sources")
                    }
                    let lead = entries.first?.offset
                    if !reading.edition.items.isEmpty {
                        if let first = entries.first {
                            NativeEditorialPhoto(asset: cover(for: first.element), height: 128)
                                .accessibilityHidden(true)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            Text(Self.illustrationLabels[language] ?? Self.illustrationLabels["en"]!)
                                .font(.caption).foregroundStyle(VEKAIDTheme.muted)
                        }
                        NativeUXCount(value: entries.count, total: scoped.count,
                                      locale: Locale(identifier: language))
                            .font(.caption.weight(.medium)).foregroundStyle(VEKAIDTheme.muted)
                            .accessibilityIdentifier("native-briefing-result-count")
                    }
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(entries, id: \.offset) { position, article in
                            let content = article.localized(language)
                            NavigationLink {
                                NativeBriefingDetail(article: article, content: content, linkLabel: text("Source"),
                                                     controlLanguage: language)
                                    .vekaidZoomDestination(position, in: articleMotion)
                            } label: {
                                VStack(alignment: .leading, spacing: 9) {
                                    HStack {
                                        if !readURLs.contains(article.url) {
                                            Circle().fill(VEKAIDTheme.accessibleAccent).frame(width: 7, height: 7)
                                                .accessibilityLabel(NativeBriefingCopy.text(.unread, language))
                                        }
                                        Text(verbatim: content.category)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer(minLength: 4)
                                        if article.isDot {
                                            Label("Dot", systemImage: "person.crop.circle")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(VEKAIDTheme.ink)
                                        }
                                        Image(systemName: "arrow.up.forward")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(VEKAIDTheme.muted)
                                            .accessibilityHidden(true)
                                    }
                                    Text(verbatim: content.title)
                                        .font(position == lead ? .title2.weight(.bold) : .headline)
                                        .foregroundStyle(VEKAIDTheme.ink)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(verbatim: content.summary)
                                        .font(.subheadline)
                                        .foregroundStyle(VEKAIDTheme.muted)
                                        .lineLimit(position == lead ? 4 : 3)
                                    Text(verbatim: article.displaySource + (article.url.host.map { " · " + $0 } ?? "") + " · " + article.date)
                                        .font(.caption).foregroundStyle(VEKAIDTheme.muted)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if content.language != language {
                                        Label(text("Article en français : traduction non disponible"), systemImage: "globe")
                                            .font(.caption).foregroundStyle(.secondary)
                                            .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
                                            .accessibilityIdentifier("native-briefing-original-language")
                                    }
                                }
                                .padding(position == lead ? 18 : 12)
                                .frame(maxWidth: .infinity, alignment: .leading)

                                .contentShape(Rectangle())
                                .environment(\.layoutDirection, content.language == "ar" ? .rightToLeft : .leftToRight)
                                .accessibilityElement(children: .combine)
                                .vekaidZoomSource(position, in: articleMotion)
                            }
                            .buttonStyle(NativeEditorialPressStyle())
                            .contextMenu {
                                Button(readingAction(isRead: readURLs.contains(article.url))) { toggleReading(article.url) }
                                ShareLink(item: article.url)
                            }
                            .accessibilityAction(named: Text(readingAction(isRead: readURLs.contains(article.url)))) { toggleReading(article.url) }
                            if position != lead { Divider().opacity(0.35).padding(.horizontal, 12) }
                        }
                    }
                }
            } else if checkedAt != nil && !refreshing {
                Text(text("Première édition en attente")).foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 18) {
                    ProgressView(text("Vérification des mises à jour…"))
                    ForEach(0..<3, id: \.self) { _ in
                        VStack(alignment: .leading, spacing: 9) {
                            RoundedRectangle(cornerRadius: 4).frame(width: 76, height: 10)
                            RoundedRectangle(cornerRadius: 4).frame(height: 17)
                            RoundedRectangle(cornerRadius: 4).frame(width: 132, height: 10)
                        }
                        .foregroundStyle(Color.secondary.opacity(0.25))
                        .accessibilityHidden(true)
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .navigationTitle(text("Veille"))
        .searchable(text: $query)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRefreshRequest) {
            NavigationStack {
                NativeProductCanvas {
                    Text(NativeBriefingCopy.text(.updateBriefing, language)).font(.title2.bold())
                    Text(NativeBriefingCopy.text(.updateHint, language))
                    Link(destination: URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/actions/workflows/briefing-refresh.yml")!) {
                        NativeUXRoute(title: NativeBriefingCopy.text(.viewResearch, language), icon: "clock.arrow.circlepath", prominent: true)
                    }
                    Link(destination: URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/issues/new?title=%5Bveille%5D%20Actualisation%20de%20la%20veille%20mondiale")!) {
                        NativeUXRoute(title: NativeBriefingCopy.text(.prepareRequest, language), icon: "square.and.pencil")
                    }
                    Text(NativeBriefingCopy.text(.requestOwnerHint, language))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .navigationTitle(NativeBriefingCopy.text(.publication, language))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button(NativeBriefingCopy.text(.close, language)) { showRefreshRequest = false } } }
            }
        }
        .scrollContentBackground(.hidden)
        .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
        .task(id: checkRevision) {
            if reading == nil {
                reading = await reader.offline()
                history = await reader.history().filter { $0.edition.generatedAt != reading?.edition.generatedAt }
            }
            await refresh()
            // Retry connection failures only while this screen is visible and foregrounded.
            for seconds in [120, 300, 900, 3600] {
                guard reading?.location != .network, failures.values.contains(where: { if case .connection = $0 { return true }; return false }) else { break }
                do { try await Task.sleep(nanoseconds: UInt64(seconds) * 1_000_000_000) } catch { return }
                guard !Task.isCancelled, briefingScenePhase == .active else { return }
                await refresh()
            }
        }
        .onChange(of: displayed?.edition.generatedAt) { _ in chosenHost = nil; selectedCategory = nil }
        .onChange(of: briefingScenePhase) { phase in
            guard phase == .active, !refreshing,
                  NativeBriefingEdition.shouldRefreshOnActivation(lastChecked: checkedAt, now: Date())
            else { return }
            checkRevision += 1
        }
        .onChange(of: language) { _ in
            // A category label belongs to its previous language.
            selectedCategory = nil
        }
        .refreshable { await refresh() }
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let reading = displayed {
                if archiveDate != nil {
                    Label(text("Archives"), systemImage: "archivebox").font(.headline)
                }
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Image(systemName: reading.edition.isCurrent(now: context.date) ? "checkmark.circle" : "clock")
                                .accessibilityHidden(true)
                            Text(text(reading.edition.isCurrent(now: context.date) ? freshness(reading.location) : "Édition ancienne"))
                                .font(.headline)
                        }
                        if !reading.edition.isCurrent(now: context.date) {
                            Text(NativeCodeRuleBook.text("Cette édition est conservée pour la lecture hors ligne. Recharger recherche une édition publiée plus récente ; cela ne force pas sa production.", "This edition is retained for offline reading. Reload checks for a newer published edition; it does not force its production.", locale: language))
                                .font(.footnote).foregroundStyle(.secondary)
                                .accessibilityIdentifier("native-briefing-stale-help")
                        }
                    }
                }
                Text(reading.publishedAt.formatted(.dateTime.year().month().day().hour().minute().locale(locale)))
                    .font(.subheadline)
                    .foregroundStyle(VEKAIDTheme.muted)
                    .accessibilityLabel(Text(text("Édition du")) + Text(": ") + Text(reading.publishedAt.formatted(.dateTime.year().month().day().hour().minute().locale(locale))))
                DisclosureGroup(text("Source") + " · " + reading.source.label, isExpanded: $showSourceDetails) {
                    if reading.location == .bundle {
                        Text(NativeBriefingCopy.text(.bundledEdition, language))
                            .font(.caption).foregroundStyle(.secondary)
                    } else if reading.location != .network {
                        Text(text("Copie locale")).font(.caption).foregroundStyle(.secondary)
                    }
                    if let retrievedAt = reading.retrievedAt {
                        Text(NativeBriefingCopy.retrievalLabel(language)).font(.caption).foregroundStyle(.secondary)
                        Text(retrievedAt.formatted(.dateTime.year().month().day().hour().minute().locale(locale)))
                            .font(.caption).foregroundStyle(.secondary)
                            .accessibilityIdentifier("native-briefing-retrieved-at")
                    }
                    if let checkedAt {
                        Text(text("Dernière vérification")).font(.caption).foregroundStyle(.secondary)
                        Text(checkedAt.formatted(.dateTime.year().month().day().hour().minute().locale(locale)))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .font(.subheadline)
                .animation(systemReduceMotion || appReduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.84), value: showSourceDetails)
            }
            if archiveDate == nil, checkedAt != nil {
                if let publication, publication.isRelevant(to: reading?.edition.generatedAt) {
                    let key: NativeExpansionCopy.Key = publication.outcome == .failed ? .publicationFailed : (publication.outcome == .noNewItems ? .noNews : .publicationConfirmed)
                    // A publication is not proof this device received that edition.
                    if publication.outcome != .published || publication.generatedAt == reading?.edition.generatedAt {
                        Label(NativeExpansionCopy.text(key, language),
                              systemImage: publication.outcome == .failed ? "exclamationmark.triangle" : "info.circle")
                            .font(.footnote.weight(.medium))
                            .accessibilityIdentifier("native-briefing-publication-status")
                        Text(publication.at.formatted(.dateTime.year().month().day().hour().minute().locale(locale)))
                            .font(.caption).foregroundStyle(VEKAIDTheme.muted)
                    } else {
                        Text(NativeExpansionCopy.text(.publicationUnknown, language)).font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                    }
                } else {
                    Text(NativeExpansionCopy.text(.publicationUnknown, language)).font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                }
            }
            if reading == nil, let checkedAt {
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
        async let remotePublication = NativeBriefingPublication.load()
        do {
            let update = try await reader.refresh()
            let previousDate = reading?.edition.generatedAt
            reading = update.reading
            if previousDate != reading?.edition.generatedAt {
                history = await reader.history().filter { $0.edition.generatedAt != reading?.edition.generatedAt }
                if !history.contains(where: { $0.edition.generatedAt == archiveDate }) { archiveDate = nil }
            }
            if let selectedCategory, !(displayed?.edition.items.contains { $0.localized(language).category == selectedCategory } ?? false) {
                self.selectedCategory = nil
            }
            checkedAt = update.checkedAt
            failures = update.failures
            cacheWriteFailed = update.cacheWriteFailed
            publication = await remotePublication
        } catch { /* Cancellation leaves the last validated state unchanged. */ }
    }
}

/// Stable public-source digests, limited to the latest 600 opened articles in this account.
enum NativeBriefingReadHistory {
    static let key = "vekaid.native.briefing.readHistory.v1"
    private static func digest(_ url: URL) -> String {
        SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
    }
    private static func values(_ data: Data) -> [String] {
        (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }
    static func readURLs(_ urls: [URL], in data: Data) -> Set<URL> {
        let ids = Set(values(data))
        guard !ids.isEmpty else { return [] }
        return Set(urls.filter { ids.contains(digest($0)) })
    }
    static func contains(_ url: URL, in data: Data) -> Bool { values(data).contains(digest(url)) }
    static func unmark(_ url: URL, in data: Data) -> Data? {
        let entries = values(data)
        let id = digest(url)
        guard entries.contains(id) else { return nil }
        return try? JSONEncoder().encode(entries.filter { $0 != id })
    }
    static func mark(_ url: URL, in data: Data) -> Data? {
        guard data.isEmpty || (try? JSONDecoder().decode([String].self, from: data)) != nil else { return nil }
        var entries = values(data)
        let id = digest(url)
        if entries.contains(id) { return nil }
        entries.append(id)
        return try? JSONEncoder().encode(Array(entries.suffix(600)))
    }
}

struct NativeBriefingDetail: View {
    let article: NativeBriefingArticle
    let content: NativeBriefingContent
    let linkLabel: String
    let controlLanguage: String
    init(article: NativeBriefingArticle, content: NativeBriefingContent, linkLabel: String, controlLanguage: String) {
        self.article = article
        self.content = content
        self.linkLabel = linkLabel
        self.controlLanguage = controlLanguage
    }
    @AppStorage(NativeReadingMode.preferenceKey) private var simplifiedReading = false
    @AppStorage(NativeAccounts.storageKey(NativeBriefingReadHistory.key)) private var readHistory = Data()
    private enum ReadingDepth: String, CaseIterable { case essential, explanation, sources }
    @State private var depth: ReadingDepth = .explanation
    @State private var captureNotice: String?

    private func expansion(_ key: NativeExpansionCopy.Key) -> String { NativeExpansionCopy.text(key, controlLanguage) }
    @Environment(\.vekaidIncreasedContrast) private var increasedContrast
    @Environment(\.colorSchemeContrast) private var systemContrast
    private var highContrast: Bool { increasedContrast || systemContrast == .increased }
    private var articleCanvas: Color { highContrast ? Color(white: 0.035) : Color(red: 0.075, green: 0.082, blue: 0.095) }
    private var articleSurface: Color { highContrast ? Color(white: 0.09) : Color(red: 0.13, green: 0.14, blue: 0.155) }
    private var articleInk: Color { Color(white: highContrast ? 1 : 0.89) }
    #if os(iOS) && canImport(AVFoundation)
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @State private var backgroundReading = false
    @StateObject private var speech = NativeBriefingSpeechPlayer()
    #endif

    var body: some View {
        ScrollViewReader { proxy in
        List {
            Section {
                highlighted(content.title, block: 0).font(.title.weight(.bold)).accessibilityAddTraits(.isHeader)
                    .listRowBackground(articleSurface)
                    .id(0)
                Text(verbatim: content.category + " · " + article.displaySource + " · " + article.date)
                    .font(.subheadline).foregroundStyle(Color(white: 0.72))
                    .listRowBackground(articleSurface)
                if content.language != controlLanguage {
                    Label(NativeBriefingLabels.lookup("Article en français : traduction non disponible", language: controlLanguage),
                          systemImage: "globe")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .environment(\.locale, Locale(identifier: controlLanguage))
                        .environment(\.layoutDirection, controlLanguage == "ar" ? .rightToLeft : .leftToRight)
                }
                #if os(iOS) && canImport(AVFoundation)
                let installedVoices = speech.voices(for: content.language)
                let selectedVoice = speech.voiceSelection(for: content.language)
                if speech.isPlaying || !installedVoices.isEmpty {
                    Toggle(NativeBriefingSpeech.backgroundLabel(controlLanguage), isOn: $backgroundReading)
                        .disabled(speech.isPlaying || speech.isPreviewing)
                    if speech.audioUnavailable {
                        Text(NativeBriefingSpeech.backgroundUnavailableLabel(controlLanguage))
                            .font(.footnote)
                    }
                    Button {
                        if speech.isPlaying { speech.togglePause() } else { depth = .explanation; speech.play(content, background: backgroundReading) }
                    } label: {
                        Label(speech.isPlaying ? NativeBriefingSpeech.playbackLabel(controlLanguage, index: speech.isPaused ? 1 : 0) : NativeBriefingSpeech.title(controlLanguage, stopping: false),
                              systemImage: speech.isPlaying ? (speech.isPaused ? "play.fill" : "pause.fill") : "speaker.wave.2")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("briefing-read-aloud")
                    if !content.sections.isEmpty {
                        Menu {
                            ForEach(content.sections.indices, id: \.self) { index in
                                Button(content.sections[index].heading) {
                                    speech.stop()
                                    depth = .explanation
                                    speech.play(content, background: backgroundReading, startingAt: 2 + 2 * index)
                                }
                            }
                        } label: {
                            Label(NativeBriefingSpeech.sectionLabel(controlLanguage), systemImage: "list.bullet.rectangle")
                        }
                        .disabled(installedVoices.isEmpty)
                        .accessibilityIdentifier("briefing-play-section")
                        .listRowBackground(articleSurface)
                    }
                    Menu {
                        Button {
                            speech.chooseVoice("", language: content.language)
                        } label: {
                            Label(NativeBriefingSpeech.voiceLabel(controlLanguage, index: 0), systemImage: selectedVoice.isEmpty ? "checkmark" : "speaker.wave.2")
                        }
                        ForEach(installedVoices, id: \.identifier) { voice in
                            Button {
                                speech.chooseVoice(voice.identifier, language: content.language)
                            } label: {
                                Label(voice.name + " · " + NativeBriefingSpeech.voiceLabel(controlLanguage, index: voice.quality == .premium ? 3 : (voice.quality == .enhanced ? 4 : 5)), systemImage: selectedVoice == voice.identifier ? "checkmark" : "speaker.wave.2")
                            }
                        }
                    } label: {
                        Label(NativeBriefingSpeech.voiceLabel(controlLanguage, index: 1), systemImage: "waveform")
                            .font(.subheadline)
                    }
                    .disabled(speech.isPlaying)
                    .listRowBackground(articleSurface)
                    Button {
                        if speech.isPreviewing { speech.stop() } else { speech.preview(language: content.language) }
                    } label: {
                        Label(speech.isPreviewing ? NativeBriefingSpeech.title(controlLanguage, stopping: true) : NativeBriefingSpeech.voiceLabel(controlLanguage, index: 2),
                              systemImage: speech.isPreviewing ? "stop.fill" : "waveform.circle")
                    }
                    .disabled(speech.isPlaying)
                    .accessibilityIdentifier("briefing-voice-preview")
                    .listRowBackground(articleSurface)
                    Menu {
                        ForEach([0.75, 0.93, 1.0, 1.15], id: \.self) { rate in
                            Button {
                                speech.setRate(rate)
                            } label: {
                                Label(rate.formatted(.number.precision(.fractionLength(2))) + "×",
                                      systemImage: speech.rateMultiplier == rate ? "checkmark" : "speedometer")
                            }
                        }
                    } label: {
                        Label(NativeBriefingSpeech.playbackLabel(controlLanguage, index: 2), systemImage: "speedometer")
                    }
                    .disabled(speech.isPlaying || speech.isPreviewing)
                    .listRowBackground(articleSurface)
                    if !installedVoices.contains(where: { $0.quality == .premium || $0.quality == .enhanced }) {
                        Text(NativeBriefingSpeech.voiceLabel(controlLanguage, index: 6))
                            .font(.footnote)
                            .foregroundStyle(articleInk)
                            .listRowBackground(articleSurface)
                    }
                } else {
                    Text(NativeBriefingSpeech.voiceLabel(controlLanguage, index: 7))
                        .font(.footnote).foregroundStyle(articleInk)
                        .listRowBackground(articleSurface)
                }
                #endif
                Picker(expansion(.explanation), selection: $depth) {
                    Text(expansion(.essential)).tag(ReadingDepth.essential)
                    Text(expansion(.explanation)).tag(ReadingDepth.explanation)
                    Text(expansion(.sources)).tag(ReadingDepth.sources)
                }
                .pickerStyle(.segmented)
                #if os(iOS) && canImport(AVFoundation)
                .disabled(speech.isPlaying)
                #endif
                .accessibilityIdentifier("native-briefing-reading-depth")
                .listRowBackground(articleSurface)
                readingText(content.summary, block: 1)
                let terms = NativeCodeIntelligence.learningGlossaryEntries(content.title + " " + content.summary + " " + content.sections.map(\.body).joined(separator: " "), locale: content.language)
                if !terms.isEmpty {
                    DisclosureGroup(NativeCodeRuleBook.text("Termes à connaître", "Terms to know", locale: controlLanguage)) {
                        ForEach(terms) { term in
                            NavigationLink {
                                NativeGlossaryDestination(locale: controlLanguage, term: term.term)
                            } label: { Text(verbatim: term.definition).font(.subheadline) }
                        }
                    }
                    .listRowBackground(articleSurface)
                }
                #if canImport(CryptoKit)
                Button {
                    do {
                        let result = try NativeBriefingCapture.capture(article, content: content)
                        switch result {
                        case .saved: captureNotice = expansion(.captured)
                        case .alreadySaved: captureNotice = expansion(.duplicate)
                        }
                    } catch NativeBriefingCapture.Conflict.inTrash {
                        captureNotice = expansion(.inTrash)
                    } catch { captureNotice = expansion(.saveError) }
                } label: { Label(expansion(.capture), systemImage: "bookmark") }
                .accessibilityIdentifier("native-briefing-capture-note")
                .listRowBackground(articleSurface)
                if let captureNotice { Text(captureNotice).font(.footnote).listRowBackground(articleSurface) }
                #endif
                NavigationLink {
                    NativeLearningThreadView(language: NativeShellLocale.resolve(controlLanguage, systemIdentifier: controlLanguage), thread: NativeLearningThread.make(article, content: content))
                } label: {
                    Label(NativeBriefingCopy.text(.openThread, controlLanguage), systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                }
                .listRowBackground(articleSurface)
            }
            ForEach(visibleSectionIndices, id: \.self) { index in
                let section = content.sections[index]
                Section {
                    readingText(section.body, block: 3 + index * 2)
                } header: {
                    highlighted(section.heading, block: 2 + index * 2)
                        .accessibilityAddTraits(.isHeader)
                        .id(2 + index * 2)
                }
            }
            if depth == .explanation {
                Section {
                    NavigationLink {
                        NativeBriefingStudyView(article: article, content: content, controlLanguage: controlLanguage)
                    } label: {
                        Label(NativeBriefingCopy.text(.checkUnderstanding, controlLanguage), systemImage: "questionmark.bubble")
                    }
                    .listRowBackground(articleSurface)
                }
            }
            Section {
                Link(destination: article.url) {
                    Label(article.displaySource, systemImage: "arrow.up.right.square")
                }
                .listRowBackground(articleSurface)
            } header: {
                Text(verbatim: linkLabel)
            }
        }
        .scrollContentBackground(.hidden)
        .background(articleCanvas.ignoresSafeArea())
        .foregroundStyle(articleInk)
        .tint(articleInk)
        .environment(\.colorScheme, .dark)
        .toolbarBackground(articleCanvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let updated = NativeBriefingReadHistory.mark(article.url, in: readHistory) { readHistory = updated }
        }
        #if os(iOS) && canImport(AVFoundation)
        .task(id: content.language) { speech.configure(language: content.language) }
        .onDisappear { speech.stop() }
        .onChange(of: scenePhase) { phase in
            if phase != .active && !speech.backgroundActive { speech.suspendPlayback() }
        }
        .onChange(of: speech.activeBlock) { block in
            guard let block else { return }
            if reduceMotion || appReduceMotion { proxy.scrollTo(block, anchor: .center) }
            else { withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(block, anchor: .center) } }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if speech.isPlaying {
                HStack {
                    Button { speech.togglePause() } label: {
                        Image(systemName: speech.isPaused ? "play.fill" : "pause.fill")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel(NativeBriefingSpeech.playbackLabel(controlLanguage, index: speech.isPaused ? 1 : 0))
                    ProgressView(value: speech.progress)
                        .accessibilityLabel(NativeBriefingSpeech.title(controlLanguage, stopping: false))
                    Button { speech.stop() } label: {
                        Image(systemName: "stop.fill").frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel(NativeBriefingSpeech.title(controlLanguage, stopping: true))
                }
                .buttonStyle(.borderless)
                .padding(.horizontal)
                .background(articleSurface)
            }
        }
        #endif
        .environment(\.locale, Locale(identifier: content.language))
        .environment(\.layoutDirection, content.language == "ar" ? .rightToLeft : .leftToRight)
        }
    }

    private func highlighted(_ value: String, block: Int) -> Text {
        #if os(iOS) && canImport(AVFoundation)
        if speech.activeBlock == block, let active = speech.activeRange {
            let plain = value.trimmingCharacters(in: .whitespacesAndNewlines)
            let clipped = NSIntersectionRange(active, NSRange(location: 0, length: (plain as NSString).length))
            if clipped.length > 0, let range = Range(clipped, in: plain) {
                return Text(verbatim: String(plain[..<range.lowerBound]))
                    + Text(verbatim: String(plain[range])).bold().foregroundColor(Color(red: 0.65, green: 0.81, blue: 1))
                    + Text(verbatim: String(plain[range.upperBound...]))
            }
        }
        #endif
        return Text(verbatim: value)
    }

    private var visibleSectionIndices: [Int] {
        switch depth {
        case .essential: return []
        case .explanation: return Array(content.sections.indices)
        case .sources:
            return article.sections.enumerated().filter {
                let key = $0.element.heading.lowercased()
                return key.contains("termes") || key.contains("limites") || key.contains("notion") || key.contains("source")
            }.map(\.offset).filter { content.sections.indices.contains($0) }
        }
    }

    private func readingText(_ value: String, block: Int) -> some View {
        highlighted(value, block: block)
            .lineSpacing(simplifiedReading ? NativeReadingMode.lineSpacing(true) : 6)
            .textSelection(.enabled)
            .listRowBackground(articleSurface)
            .id(block)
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
