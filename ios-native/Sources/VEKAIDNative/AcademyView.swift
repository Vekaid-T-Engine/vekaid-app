import SwiftUI
import Foundation
import UniformTypeIdentifiers

enum AcademyRoute: Hashable {
    case certifications
    // Keep the session alive after its last saved answer removes the start link from the library.
    case daily([Int], anchor: String)
}

struct AcademyView: View {
    @Environment(\.locale) private var systemLocale
    @Namespace private var academyMotion
    @State private var catalogue: AcademyIndex?
    @State private var practiceDomains: [AcademyPracticeDomain] = []
    @State private var practiceDataFailed = false
    @State private var language: AcademyLanguage?
    @AppStorage(NativeShellLocale.preferenceKey) private var chosenLocale = ""
    @State private var query = ""
    @State private var progress = AcademyProgress()
    @State private var progressOwner = NativeAccountLoadToken()
    @State private var progressViewID = UUID()
    private static let progressChanged = Notification.Name("VEKAID.Academy.progressCommitted")
    @State private var dataFailed = false
    @State private var persistenceFailed = false
    @State private var storeURL: URL?
    @State private var importing = false
    @State private var importPreview: AcademyNativeBackup.Preview?
    @State private var exportDocument: AcademyBackupDocument?
    @State private var exporting = false
    @State private var backupNotice: AcademyNativeBackupCopy.Key?
    @State private var importError: AcademyMigrationCopy.Key?
    @State private var importedCount: Int?
    @State private var focusCybersecurity: Bool
    @State private var confirmDailyRestart = false
    @AppStorage private var preferredCareerID: Int
    @AppStorage(NativeAccounts.storageKey(NativeLearnerProfile.storageKey)) private var storedProfile = ""
    @AppStorage(NativeAccounts.storageKey(NativeAccounts.personalPlanMinutesKey)) private var planMinutes = 15
    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.interestKey)) private var personalInterest = ""

    @AppStorage(NativeAccounts.storageKey(NativePersonalSetup.levelKey)) private var personalLevel = ""
    @State private var allStudyCards = false
    private let targetLessonID: Int?
    @State private var browseAfterMissingTarget = false

    private var preferredLessonIDs: [Int] {
        let roleIDs: [Int]
        switch profile {
        case .beginner: roleIDs = [0, 28, 29, 2, 3, 5]
        case .student: roleIDs = [35, 41, 45, 48, 3, 13]
        case .technician: roleIDs = [0, 29, 28, 30, 33, 34, 2]
        case .developer: roleIDs = [3, 8, 13, 14, 15, 6, 7]
        case .itPro: roleIDs = [19, 20, 21, 22, 9, 33, 34]
        case .cyberSwitch: roleIDs = [31, 25, 5, 7, 26, 27, 32]
        case nil: roleIDs = []
        }
        let interestIDs: [Int]
        switch personalInterest {
        case "security": interestIDs = [5, 7, 31, 32, 25]
        case "ai": interestIDs = [13, 14, 16]
        case "dev": interestIDs = [3, 8, 15]
        case "systems": interestIDs = [28, 29, 30, 33, 34]
        default: interestIDs = []
        }
        let ids = focusCybersecurity ? (roleIDs + interestIDs) : (interestIDs + roleIDs)
        return ids.reduce(into: [Int]()) { if !$0.contains($1) { $0.append($1) } }
    }

    private func personalLessons(_ lessons: [AcademyLesson]) -> [AcademyLesson] {
        let ids = preferredLessonIDs
        guard !ids.isEmpty else { return lessons }
        let matches = ids.compactMap { id in lessons.first { $0.id == id } }
        return matches.isEmpty ? lessons : matches
    }

    private var profile: NativeLearnerProfile? {
        focusCybersecurity ? .cyberSwitch : NativeLearnerProfile.stored(storedProfile)
    }

    init(preselectingCybersecurity: Bool = false, targetLessonID: Int? = nil) {
        self.targetLessonID = targetLessonID
        _focusCybersecurity = State(initialValue: preselectingCybersecurity)
        _preferredCareerID = AppStorage(wrappedValue: -1, NativeAccounts.storageKey(NativeAccounts.careerGoalKey))
    }

    private var shell: NativeShellLocale {
        NativeShellLocale.resolve(chosenLocale, systemIdentifier: systemLocale.identifier)
    }
    private func migration(_ key: AcademyMigrationCopy.Key) -> String {
        AcademyMigrationCopy.text(key, locale: shell.identifier)
    }

    private func backup(_ key: AcademyNativeBackupCopy.Key) -> String {
        AcademyNativeBackupCopy.text(key, locale: shell.identifier)
    }

    var body: some View {
        Group {
            if let catalogue, let language {
                Group {
                    if let targetLessonID, !browseAfterMissingTarget {
                        if let lesson = (language.lessons + practiceDomains.flatMap(\.questions)).first(where: { $0.id == targetLessonID }) {
                            detail(lesson, language, sequence: [lesson])
                        } else {
                            VStack(spacing: 16) {
                                Text(practiceDataFailed ? migration(.loadFailed) : NativeWorkspaceCopy.text(.noResults, language.locale))
                                    .foregroundStyle(.secondary)
                                Button(migration(.retry), action: load)
                                Button(shell.text(.academy)) { browseAfterMissingTarget = true }
                            }.padding()
                        }
                    } else {
                        library(catalogue, language)
                    }
                }
                .environment(\.locale, Locale(identifier: language.locale))
                .environment(\.layoutDirection, language.locale == "ar" ? .rightToLeft : .leftToRight)
            } else if dataFailed {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .accessibilityHidden(true)
                    Text(migration(.loadFailed))
                    Button(migration(.retry), action: load)
                }
                .padding()
            } else {
                ProgressView()
            }
        }
        .navigationTitle(shell.text(.academy))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: AcademyRoute.self) { route in
            switch route {
            case let .daily(ids, anchor):
                if let language {
                    let byID = Dictionary(uniqueKeysWithValues: language.lessons.map { ($0.id, $0) })
                    let sequence = ids.compactMap { byID[$0] }
                    if let first = sequence.first {
                        detail(first, language, sequence: sequence,
                               daily: anchor == "academy-review" || anchor == "academy-resume",
                               resuming: anchor == "academy-resume")
                            .vekaidZoomDestination(anchor, in: academyMotion)
                            .environment(\.locale, Locale(identifier: language.locale))
                            .environment(\.layoutDirection, language.locale == "ar" ? .rightToLeft : .leftToRight)
                    }
                }
            case .certifications:
                if let catalogue, let language {
                    AcademyCertificationView(index: catalogue, language: language, progress: $progress,
                                             disabled: persistenceFailed, save: save, practiceDomains: practiceDomains) { lesson, lessons in
                        detail(lesson, language, sequence: lessons)
                    }
                    .environment(\.locale, Locale(identifier: language.locale))
                    .environment(\.layoutDirection, language.locale == "ar" ? .rightToLeft : .leftToRight)
                } else if dataFailed {
                    Button(migration(.retry), action: load)
                } else {
                    ProgressView()
                }
            }
        }
        .task(id: chosenLocale + systemLocale.identifier) { load() }
        .onReceive(NotificationCenter.default.publisher(for: Self.progressChanged)) { event in
            guard let sender = event.object as? UUID, sender != progressViewID,
                  progressOwner.matchesCurrent(), let storeURL,
                  (try? AcademyProgress.url()) == storeURL else { return }
            do {
                progress = try AcademyProgress.read(at: storeURL)
                persistenceFailed = false
            } catch { persistenceFailed = true }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                guard let catalogue, let storeURL, !persistenceFailed else { return }
                let bytes = try AcademyWebImport.readSelectedFile(url)
                let disk = try AcademyProgress.read(at: storeURL)
                importPreview = try AcademyNativeBackup.plan(bytes, current: disk, catalogue: catalogue)
                importedCount = nil
                backupNotice = nil
            } catch let error as CocoaError where error.code == .userCancelled {
                // A dismissed file picker has no side effect.
            } catch {
                importPreview = nil
                importError = importMessage(error)
            }
        }
        .fileExporter(isPresented: $exporting, document: exportDocument,
                      contentType: .json, defaultFilename: "vekaid-academy") { result in
            defer { exportDocument = nil }
            switch result {
            case .success: backupNotice = .exported
            case .failure(let error):
                if (error as? CocoaError)?.code != .userCancelled { backupNotice = .exportFailed }
            }
        }
        .sheet(isPresented: Binding(get: { importPreview != nil }, set: { if !$0 { importPreview = nil } })) {
            if let preview = importPreview {
                AcademyImportPreview(preview: preview, language: shell, confirm: commitImport, cancel: { importPreview = nil })
            }
        }
        .alert(migration(.importProgress), isPresented: Binding(get: { importError != nil },
              set: { if !$0 { importError = nil } })) {
            Button(migration(.close), role: .cancel) { importError = nil }
        } message: {
            Text(importError.map { migration($0) } ?? "")
        }
    }

    private func library(_ index: AcademyIndex, _ language: AcademyLanguage) -> some View {
        NativeProductCanvas {
            // The active filter comes first: a learner sent here by a suggestion sees at once that
            // the list is filtered and how to see everything (it used to sit below the settings).
            if focusCybersecurity {
                NativeProductGroup(NativeOnboarding.title(.cybersecurity, locale: language.locale)) {
                    Button(language.text("Toutes les ressources")) { focusCybersecurity = false }
                        .vekaidSystemAction(emphasis: .secondary)
                        .accessibilityIdentifier("academy-onboarding-clear-focus")
                }
            }
            NativeEditorialPhoto(asset: profile?.academyEditorialAsset ?? "EditorialLearning", height: 146)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .accessibilityHidden(true)
            let recommendedDomains = AcademyPracticeBank.personalizedDomains(profile: profile, interest: personalInterest, in: practiceDomains)
            if !recommendedDomains.isEmpty {
                profilePractice(profile, language, domains: recommendedDomains)
                roleDomains(language, domains: recommendedDomains)
            }
            Text(NativeCodeRuleBook.text("Commence par la révision du jour : lis l’explication, réponds, puis essaie l’exercice. Les questions étudiées et les réponses correctes sont deux indicateurs différents.", "Start with today’s review: read the explanation, answer, then try the exercise. Studied questions and correct answers are different measures.", locale: language.locale))
                .font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
            NavigationLink {
                AcademyPersonalPlan(language: language, domains: practiceDomains, certifications: index.certifications, progress: $progress) { lesson, lessons in
                    detail(lesson, language, sequence: lessons)
                }
            } label: {
                NativeProductRoute(title: guide("Créer mon propre parcours", "Build my own learning plan", language),
                                   icon: "scope", detail: guide("Objectif, domaine et temps disponible", "Goal, topic and available time", language))
            }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-personal-plan")
            TimelineView(.periodic(from: .now, by: 60)) { _ in
                reviewSection(language, now: Date())
            }
            NavigationLink {
                AcademyKnowledgeLibrary(language: language, lessons: language.lessons + practiceDomains.flatMap(\.questions))
            } label: {
                NativeProductRoute(title: AcademyBrowserCopy.text(.dictionary, locale: language.locale),
                                   icon: "books.vertical", detail: "\(language.lessons.count + practiceDomains.flatMap(\.questions).count) " + guide("fiches consultables sans quiz", "reference cards without quizzes", language))
            }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-knowledge-library")
            practiceSection(language)
            VStack(alignment: .leading, spacing: 0) {
            NavigationLink {
                AcademyCertificationView(index: index, language: language, progress: $progress,
                                         disabled: persistenceFailed, save: save, practiceDomains: practiceDomains) { lesson, lessons in
                    detail(lesson, language, sequence: lessons)
                }
                .vekaidZoomDestination("academy-certifications", in: academyMotion)
            } label: {
                NativeProductRoute(title: language.text("Parcours certifications"), icon: "checkmark.seal")
                    .vekaidZoomSource("academy-certifications", in: academyMotion)
            }.buttonStyle(NativeEditorialPressStyle())
            NavigationLink {
                AcademyCareerView(items: index.careers, language: language, progress: $progress, preferredCareerID: $preferredCareerID, certifications: index.certifications, practiceDomains: practiceDomains) { lesson, lessons in
                    detail(lesson, language, sequence: lessons)
                }
                .vekaidZoomDestination("academy-careers", in: academyMotion)
            } label: {
                NativeProductRoute(title: guide("Mon parcours professionnel", "My career path", language),
                                   icon: "point.topleft.down.to.point.bottomright.curvepath",
                                   detail: index.careers.first(where: { $0.id == preferredCareerID }).map { language.text($0.name) } ?? guide("Choisir un objectif", "Choose a goal", language))
                    .vekaidZoomSource("academy-careers", in: academyMotion)
            }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-career-library")
            }
            if profile == .technician || personalInterest == "systems" {
                roadmapRoute(language)
            } else {
                DisclosureGroup(guide("Modèles de programmes", "Example programmes", language)) {
                    Text(guide("Ce programme est facultatif. Sa progression reste disponible.", "This programme is optional. Its progress remains available.", language))
                        .font(.footnote).foregroundStyle(.secondary)
                    roadmapRoute(language)
                }
            }
            // A navigation row here spans the entire canvas, not an orphaned
            // third tile with a narrow, hyphenated label.
            let evidenceShell = NativeShellLocale.resolve(language.locale, systemIdentifier: systemLocale.identifier)
            NavigationLink {
                AcademySafetyExercises(language: evidenceShell)
            } label: {
                NativeUXRoute(title: guide("Exercices de cybersécurité", "Cybersecurity exercises", language), icon: "shield.checkered")
            }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-safety-exercises")
            NavigationLink {
                NativeSkillEvidenceView(language: evidenceShell)
            } label: {
                NativeUXRoute(title: NativeSkillEvidenceView.title(evidenceShell), icon: "list.bullet.clipboard")
            }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-evidence-library")
            // Refinement lot 2c: paths above, settings here (progress backup first, then language),
            // study cards below. The backup keeps its place: reachable without scrolling the cards
            // (NativeAcademyMigrationJourneyTests failed once on SDK 26 with the language above it).
            VStack(alignment: .leading, spacing: 14) {
                DisclosureGroup(backup(.title)) {
                    Button { importing = true } label: {
                        Label(migration(.importProgress), systemImage: "square.and.arrow.down")
                    }
                    .disabled(persistenceFailed || storeURL == nil)
                    .accessibilityIdentifier("academy-import-progress")
                    Button(action: prepareExport) {
                        Label(backup(.export), systemImage: "square.and.arrow.up")
                    }
                    .disabled(persistenceFailed || storeURL == nil)
                    .accessibilityIdentifier("academy-export-progress")
                    Text(backup(.instructions)).font(.footnote).foregroundStyle(.secondary)
                    if let backupNotice {
                        Text(backup(backupNotice)).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let importedCount {
                        LabeledContent(migration(.imported), value: importedCount.formatted(.number.locale(shell.locale)))
                            .font(.footnote)
                    }
                }
                Picker(selection: $chosenLocale) {
                    Text(shell.text(.systemLanguage)).tag("")
                    ForEach(index.locales, id: \.self) { tag in
                        Text(Locale(identifier: tag).localizedString(forIdentifier: tag) ?? tag).tag(tag)
                    }
                } label: {
                    Label(language.text("Langue"), systemImage: "globe")
                }.pickerStyle(.menu)
            }
            .padding(14)
            .background(VEKAIDTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            NativeProductGroup(language.text(focusCybersecurity ? "Sécurité" : "Fiche pédagogique")) {
                let results = language.results(query)
                let hits = focusCybersecurity ? results.filter { NativeOnboarding.isCybersecurityLesson($0.id) } :
                    (allStudyCards || !query.isEmpty ? results : personalLessons(results))
                if !focusCybersecurity && !preferredLessonIDs.isEmpty {
                    Button(allStudyCards ? guide("Afficher mon parcours", "Show my path", language) : guide("Afficher toutes les fiches", "Show all cards", language)) {
                        allStudyCards.toggle()
                    }.vekaidSystemAction(emphasis: .quiet)
                }
                if hits.isEmpty {
                    HStack(alignment: .center, spacing: 12) {
                        NativeVekCompanion(mood: .searching, size: 48)
                        VStack(alignment: .leading, spacing: 8) {
                            Text(language.text("Aucun résultat")).foregroundStyle(.secondary)
                            if !query.isEmpty {
                                Button(NativeReleaseQualityCopy.text(.clearFilters, shell.identifier)) { query = "" }
                                    .vekaidSystemAction(emphasis: .quiet)
                                    .accessibilityIdentifier("academy-clear-empty-search")
                            }
                        }
                    }
                }
                LazyVStack(spacing: 10) {
                ForEach(hits) { lesson in
                    NavigationLink {
                        detail(lesson, language, sequence: hits)
                            .vekaidZoomDestination("lesson-" + String(lesson.id), in: academyMotion)
                    } label: {
                        HStack(alignment: .center, spacing: 12) {
                            Image(systemName: progress.reviews[lesson.id] != nil ? "checkmark.circle.fill" : "book.closed")
                                .font(.body.weight(.medium))
                                .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                .frame(width: 22)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 6) {
                            Text(lesson.title).font(.headline)
                                .foregroundStyle(VEKAIDTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(lesson.topic).font(.caption.weight(.semibold))
                                .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                .fixedSize(horizontal: false, vertical: true)
                            // Progress at a glance (refinement lot 4): the state also has a shape, not only words.
                            let studied = progress.reviews[lesson.id] != nil
                            Label(language.text(studied ? "Déjà étudiée" : "À découvrir"),
                                  systemImage: studied ? "checkmark.circle.fill" : "circle.dashed")
                                .font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.forward")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(VEKAIDTheme.muted)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                        .vekaidZoomSource("lesson-" + String(lesson.id), in: academyMotion)
                    }.buttonStyle(NativeEditorialPressStyle())
                }
                }
            }

        }
        .scrollContentBackground(.hidden)
        .searchable(text: $query, prompt: Text(language.text("Rechercher une compétence")))
    }

    @ViewBuilder private func profilePractice(_ profile: NativeLearnerProfile?, _ language: AcademyLanguage, domains: [AcademyPracticeDomain]) -> some View {
        let sequence = AcademyPracticeBank.mixed(lessons: domains.flatMap(\.questions), progress: progress,
                                                  limit: AcademyPracticeBank.personalizedSessionSize(minutes: planMinutes, level: personalLevel))
        if let first = sequence.first {
            let count = sequence.count.formatted(.number.locale(Locale(identifier: language.locale)))
            let title = NativeLearnerProfileCopy.text(.forYou, language.locale) + (profile.map { " · " + $0.name(language.locale) } ?? "")
            let topics = domains.map { $0.title(language) }.joined(separator: " · ")
            NavigationLink { detail(first, language, sequence: sequence) } label: {
                NativeProductRoute(title: title, icon: profile?.icon ?? "book.closed",
                                   detail: AcademySessionCopy.text(.practice, locale: language.locale) + " (\(count))\n" + topics)
            }
            .buttonStyle(NativeEditorialPressStyle())
            .accessibilityIdentifier("academy-profile-practice-\(profile?.rawValue ?? "interest")")
            if language.locale != "fr" && language.locale != "en" {
                Text(language.text("Certaines fiches restent en français."))
                    .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
            }
        }
    }

    @ViewBuilder private func roleDomains(_ language: AcademyLanguage, domains: [AcademyPracticeDomain]) -> some View {
        if !domains.isEmpty {
            NativeProductGroup(guide("Tes ateliers prioritaires", "Your priority workshops", language)) {
                ForEach(domains) { domain in
                    let questions = domain.questions
                    let studied = questions.filter { progress.reviews[$0.id] != nil }.count
                    let sequence = AcademyPracticeBank.mixed(lessons: questions, progress: progress,
                                                           limit: AcademyPracticeBank.personalizedSessionSize(minutes: planMinutes, level: personalLevel))
                    if let first = sequence.first {
                        NavigationLink { detail(first, language, sequence: sequence) } label: {
                            NativeProductRoute(title: domain.title(language), icon: "book.closed",
                                               detail: "\(studied)/\(questions.count) " + guide("étudiées · pratiquer", "studied · practice", language))
                        }.buttonStyle(NativeEditorialPressStyle())
                            .accessibilityIdentifier("academy-role-domain-\(domain.id)")
                    }
                }
            }
        }
    }

    @ViewBuilder private func practiceSection(_ language: AcademyLanguage) -> some View {
        if !practiceDomains.isEmpty {
            NativeProductGroup(AcademySessionCopy.text(.practice, locale: language.locale)) {
                if language.locale != "fr" && language.locale != "en" {
                    Text(language.text("Certaines fiches restent en français."))
                        .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
                }
                NavigationLink {
                    AcademyPracticeBrowser(language: language, domains: practiceDomains, progress: $progress) { lesson, lessons in
                        detail(lesson, language, sequence: lessons)
                    }
                } label: {
                    NativeProductRoute(title: guide("Tous les domaines et quiz mixtes", "All domains and mixed quizzes", language),
                                       icon: "square.grid.2x2", detail: "\(practiceDomains.count) " + guide("domaines · choisir et pratiquer", "domains · choose and practice", language))
                }
                .buttonStyle(NativeEditorialPressStyle())
                .accessibilityIdentifier("academy-practice-browser")
                // Preserve the familiar first route; all other courses are in the searchable catalog.
                ForEach(practiceDomains.prefix(1)) { domain in
                    let questions = domain.questions
                    let correct = questions.filter { progress.reviews[$0.id]?.correct == true }.count
                    let sequence = AcademySession.daily(lessons: questions, progress: progress)
                    if let first = sequence.first {
                        NavigationLink { detail(first, language, sequence: sequence) } label: {
                            NativeProductRoute(title: domain.title(language), icon: "book.closed",
                                               detail: "\(correct) / \(questions.count) " + guide("correctes", "correct", language))
                        }
                        .buttonStyle(NativeEditorialPressStyle())
                        .accessibilityIdentifier("academy-practice-\(domain.id)")
                    }
                }
            }
        } else if practiceDataFailed {
            Button(language.text("Réessayer"), action: load)
                .accessibilityLabel(language.text("Impossible de charger les données."))
        }
    }

    private func roadmapRoute(_ language: AcademyLanguage) -> some View {
        let all = AcademyRoadmap.courses + AcademyRoadmap.practice
        let completed = AcademyRoadmap.count(all, in: progress)
        return NavigationLink {
            AcademyRoadmapView(language: language, progress: $progress,
                               disabled: persistenceFailed || storeURL == nil, save: save,
                               practice: practiceDomains.flatMap(\.questions)) { first, pair in
                detail(first, language, sequence: pair)
            }
                .vekaidZoomDestination("academy-roadmap", in: academyMotion)
        } label: {
            NativeProductRoute(title: guide("Support IT · parcours 12 semaines", "IT support · 12-week programme", language),
                               icon: "calendar.badge.checkmark",
                               detail: "\(completed)/\(all.count) " + guide("éléments terminés", "items completed", language))
                .vekaidZoomSource("academy-roadmap", in: academyMotion)
        }.buttonStyle(NativeEditorialPressStyle()).accessibilityIdentifier("academy-roadmap")
    }

    private func guide(_ fr: String, _ en: String, _ language: AcademyLanguage) -> String {
        language.locale == "fr" ? fr : en
    }

    private func reviewSection(_ language: AcademyLanguage, now: Date) -> some View {
        let limit = AcademyPracticeBank.personalizedSessionSize(minutes: planMinutes, level: personalLevel)
        let queue = Array(progress.adaptiveDailyQueue(in: language.lessons, preferredIDs: preferredLessonIDs, now: now).prefix(limit))
        let byID = Dictionary(uniqueKeysWithValues: language.lessons.map { ($0.id, $0) })
        let checkpoint = progress.dailyCheckpoint.flatMap { value in
            value.valid && value.lessonIDs.allSatisfy { byID[$0] != nil } ? value : nil
        }
        let studied = progress.studiedToday(in: language.lessons, now: now)
        let mistakes = studied.filter { progress.reviews[$0.id]?.correct == false }
        let lifetime = language.lessons.filter { progress.reviews[$0.id] != nil }.count
        return VStack(alignment: .leading, spacing: 12) {
            Text(language.text("Session quotidienne"))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            AcademyReviewCard(due: queue.count, studied: studied.count, total: language.lessons.count, language: language)
            let practiceCount = progress.studiedToday(in: practiceDomains.flatMap(\.questions), now: now).count
            if practiceCount > 0 {
                LabeledContent(AcademySessionCopy.text(.practice, locale: language.locale) + " · " + now.formatted(.dateTime.day().month().locale(Locale(identifier: language.locale))),
                               value: practiceCount.formatted(.number.locale(Locale(identifier: language.locale))))
                    .font(.footnote)
                    .accessibilityIdentifier("academy-practice-today")
            }
            LabeledContent(guide("Historique : fiches déjà étudiées", "Lifetime: cards studied", language), value: "\(lifetime) / \(language.lessons.count)").font(.footnote)
            Text(guide("Le compteur du jour repart à zéro à minuit. Tes acquis restent enregistrés.", "The daily counter resets at midnight. Your learning history is preserved.", language)).font(.footnote).foregroundStyle(.secondary)
            let successful = language.lessons.filter { progress.reviews[$0.id]?.correct == true }.count
            LabeledContent(guide("Correctes à la dernière réponse (historique)", "Correct on last answer (lifetime)", language),
                           value: "\(successful.formatted(.number.locale(Locale(identifier: language.locale)))) / \(language.lessons.count.formatted(.number.locale(Locale(identifier: language.locale))))")
                .font(.subheadline)
                .accessibilityIdentifier("academy-successful-lessons")
            if let checkpoint, !checkpoint.finished, let next = byID[checkpoint.lessonIDs[checkpoint.position]] {
                NavigationLink(value: AcademyRoute.daily(checkpoint.lessonIDs, anchor: "academy-resume")) {
                    NativeProductRoute(title: AcademySessionCopy.text(.resume, locale: language.locale), icon: "play.fill", detail: next.title)
                        .vekaidZoomSource("academy-resume", in: academyMotion)
                }.buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("academy-primary-review")
            } else if let next = queue.first {
                NavigationLink(value: AcademyRoute.daily(queue.map(\.id), anchor: "academy-review")) {
                    NativeProductRoute(title: language.text("Commencer une révision"),
                                       icon: "play.fill", detail: next.title)
                        .vekaidZoomSource("academy-review", in: academyMotion)
                }.buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("academy-primary-review")
            } else {
                Label(guide("Ton parcours du jour est terminé.", "Your daily path is complete.", language), systemImage: "checkmark.circle")
            }
            if let checkpoint, checkpoint.finished {
                NavigationLink(value: AcademyRoute.daily(checkpoint.lessonIDs, anchor: "academy-resume")) {
                    NativeProductRoute(title: AcademySessionCopy.text(.lastResults, locale: language.locale), icon: "chart.bar")
                        .vekaidZoomSource("academy-resume", in: academyMotion)
                }.buttonStyle(NativeEditorialPressStyle())
            }
            if !mistakes.isEmpty {
                NavigationLink(value: AcademyRoute.daily(mistakes.map(\.id), anchor: "academy-mistakes")) {
                    NativeProductRoute(title: AcademySessionCopy.text(.retry, locale: language.locale) + " (\(mistakes.count))",
                                       icon: "arrow.triangle.2.circlepath")
                        .vekaidZoomSource("academy-mistakes", in: academyMotion)
                }
                .buttonStyle(NativeEditorialPressStyle())
                .accessibilityIdentifier("academy-daily-mistakes")
            }
            Button {
                confirmDailyRestart = true
            } label: {
                Label(guide("Repartir à zéro aujourd’hui", "Restart today's progress", language), systemImage: "arrow.counterclockwise")
            }
            .vekaidSystemAction(emphasis: .secondary)
            .disabled(persistenceFailed || storeURL == nil)
            .accessibilityIdentifier("academy-daily-reset")
            .alert(guide("Nouvelle révision ?", "Start a new review?", language), isPresented: $confirmDailyRestart) {
                Button(guide("Recommencer", "Restart", language)) {
                    var next = progress
                    next.restartDaily(now: Date())
                    _ = save(next)
                }
                Button(guide("Annuler", "Cancel", language), role: .cancel) {}
            } message: {
                Text(guide("Le compteur quotidien revient à zéro, sans effacer les acquis ni les certifications.", "The daily counter returns to zero without deleting your learning history or certifications.", language))
            }
            if persistenceFailed {
                Button(language.text("Enregistrement impossible. Réessaie."), action: load)
            }
            Text(language.text("Cours, exercices et révisions hors connexion"))
                .font(.footnote).foregroundStyle(VEKAIDTheme.muted)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(VEKAIDTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func detail(_ lesson: AcademyLesson, _ language: AcademyLanguage,
                        sequence: [AcademyLesson], daily: Bool = false, resuming: Bool = false) -> some View {
        AcademySessionView(lessons: sequence, startingAt: lesson.id, language: language,
                           disabled: persistenceFailed || storeURL == nil,
                           daily: daily, checkpoint: resuming ? progress.dailyCheckpoint : nil,
                           saveCheckpoint: { checkpoint in
                               guard daily else { return true }
                               if progress.dailyCheckpoint == checkpoint { return true }
                               var next = progress
                               next.dailyCheckpoint = checkpoint
                               return save(next)
                           },
                           hasReview: { progress.reviews[$0] != nil },
                           forget: { id in
                               var next = progress
                               next.reviews.removeValue(forKey: id)
                               if next.dailyCheckpoint?.lessonIDs.contains(id) == true { next.dailyCheckpoint = nil }
                               return save(next)
                           }) { current, isCorrect, proposed in
            var next = progress
            let review = AcademyReview.answer(correct: isCorrect, prior: next.reviews[current.id], now: Date())
            next.reviews[current.id] = review
            // Persist grading and the answered checkpoint in the same atomic progress write.
            if daily { next.dailyCheckpoint = proposed.checkpoint(review: review) }
            return save(next) ? review : nil
        }
    }

    private func load() {
        guard progressOwner.matchesCurrent() else { return }
        do {
            let index = try AcademyCatalog.index()
            let code = AcademyCatalog.preferredLocale(chosenLocale.isEmpty ? systemLocale.identifier : chosenLocale,
                                                       supported: index.locales)
            let pack = try AcademyCatalog.language(code, index: index)
            catalogue = index
            language = pack
            dataFailed = false
            do {
                practiceDomains = try AcademyPracticeBank.domains(locale: code)
                practiceDataFailed = false
            } catch {
                practiceDomains = []
                practiceDataFailed = true
            }
        } catch {
            if catalogue == nil { dataFailed = true }
        }
        do {
            let target = try AcademyProgress.url()
            progress = try AcademyProgress.read(at: target)
            storeURL = target
            persistenceFailed = false
        } catch {
            // Keep the last in-memory data. Never overwrite an unreadable progress file.
            storeURL = nil
            persistenceFailed = true
        }
    }

    private func save(_ next: AcademyProgress) -> Bool {
        guard progressOwner.matchesCurrent(), let storeURL, !persistenceFailed else { return false }
        do {
            guard try AcademyProgress.url() == storeURL else { persistenceFailed = true; return false }
            let current = try AcademyProgress.read(at: storeURL)
            guard current == progress else {
                progress = current
                return false
            }
            try next.write(at: storeURL)
            progress = next
            NotificationCenter.default.post(name: Self.progressChanged, object: progressViewID)
            return true
        } catch {
            persistenceFailed = true
            return false
        }
    }

    private func prepareExport() {
        guard progressOwner.matchesCurrent(), let catalogue, let storeURL, !persistenceFailed,
              (try? AcademyProgress.url()) == storeURL else { return }
        backupNotice = nil
        do {
            exportDocument = AcademyBackupDocument(bytes: try AcademyNativeBackup.encode(
                AcademyProgress.read(at: storeURL), catalogue: catalogue
            ))
            exporting = true
        } catch { backupNotice = .exportFailed }
    }

    private func commitImport() {
        guard progressOwner.matchesCurrent(), let preview = importPreview, let storeURL, !persistenceFailed,
              (try? AcademyProgress.url()) == storeURL else { return }
        importPreview = nil
        do {
            progress = try preview.commit(at: storeURL)
            NotificationCenter.default.post(name: Self.progressChanged, object: progressViewID)
            if preview.isNative { backupNotice = .restored }
            else { importedCount = preview.reviewAdditions }
        } catch {
            load()
            importError = importMessage(error)
        }
    }

    private func importMessage(_ error: Error) -> AcademyMigrationCopy.Key {
        switch error as? AcademyWebImport.Rejection {
        case .changed: return .stale
        case .size: return .size
        case .format, .curriculum: return .incompatible
        case .duplicate, .inconsistent, .malformed: return .inconsistent
        case nil: return .storage
        }
    }

}

private struct AcademyBackupDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let bytes: Data

    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents,
              !bytes.isEmpty, bytes.count <= AcademyNativeBackup.maxBytes
        else { throw AcademyWebImport.Rejection.size }
        self.bytes = bytes
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: bytes)
    }
}

private struct AcademyImportPreview: View {
    let preview: AcademyNativeBackup.Preview
    let language: NativeShellLocale
    let confirm: () -> Void
    let cancel: () -> Void

    private func copy(_ key: AcademyMigrationCopy.Key) -> String {
        AcademyMigrationCopy.text(key, locale: language.identifier)
    }

    var body: some View {
        NavigationStack {
            VEKAIDSignatureList {
                LabeledContent(copy(.adding), value: preview.reviewAdditions.formatted(.number.locale(language.locale)))
                LabeledContent(copy(.kept), value: preview.keptReviews.formatted(.number.locale(language.locale)))
                if preview.isNative {
                    LabeledContent(AcademyNativeBackupCopy.text(.certificationAdditions, locale: language.identifier),
                                   value: preview.certificationAdditions.formatted(.number.locale(language.locale)))
                    LabeledContent(AcademyNativeBackupCopy.text(.certificationKept, locale: language.identifier),
                                   value: preview.keptCertifications.formatted(.number.locale(language.locale)))
                }
                Text(copy(.privacy))
                    .font(.footnote).foregroundStyle(.secondary)
                if preview.hasChanges {
                    Button(copy(.confirm), action: confirm).buttonStyle(.borderedProminent)
                }
            }
            .navigationTitle(copy(.preview))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(copy(.close), action: cancel) } }
        }
        .environment(\.locale, language.locale)
        .environment(\.layoutDirection, language.isRightToLeft ? .rightToLeft : .leftToRight)
    }
}

private struct AcademyReviewCard: View {
    let due, studied, total: Int
    let language: AcademyLanguage
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @Environment(\.dynamicTypeSize) private var type
    private var fraction: Double { min(1, max(0, Double(studied) / Double(max(1, total)))) }
    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            if !type.isAccessibilitySize {
                ZStack {
                    Circle().stroke(VEKAIDTheme.muted.opacity(systemContrast == .increased || appContrast ? 0.65 : 0.25), lineWidth: 4)
                    Circle().trim(from: 0, to: fraction)
                        .stroke(VEKAIDTheme.accessibleAccent, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(systemReduceMotion || appReduceMotion ? nil : .easeInOut(duration: 0.4), value: fraction)
                    Text("\(studied)/\(total)")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(VEKAIDTheme.ink)
                }
                .frame(width: 56, height: 56)
                .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(language.label("{n} fiches à réviser", numbers: [due]))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(VEKAIDTheme.ink)
                Text(language.locale == "fr" ? "\(studied) / \(total) étudiées aujourd’hui" : "\(studied) / \(total) studied today")
                    .font(.subheadline)
                    .foregroundStyle(VEKAIDTheme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Quiet, high-contrast reading surfaces used only inside Academy's content.
/// The graphite app, navigation and native dock remain unchanged.
private enum AcademyPaper {
    static let canvas = VEKAIDTheme.readingCanvas
    static let ink = VEKAIDTheme.readingInk
    static let muted = VEKAIDTheme.readingMuted
    static let accent = VEKAIDTheme.readingAccent
    static let border = VEKAIDTheme.readingBorder
    static let selected = VEKAIDTheme.readingSelected
    static let answerSurface = VEKAIDTheme.readingAnswerSurface
    static let correct = VEKAIDTheme.readingCorrect
    static let incorrect = VEKAIDTheme.readingIncorrect
}

private struct AcademyPaperList<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        List {
            Group { content() }
                .listRowBackground(Color.clear)
                .listRowSeparatorTint(AcademyPaper.border)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background {
            ZStack {
                AcademyPaper.canvas
                VEKAIDSurfaceTexture(paper: true)
            }
        }
        .foregroundStyle(AcademyPaper.ink)
        .tint(AcademyPaper.accent)
        .environment(\.colorScheme, .light)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbarBackground(AcademyPaper.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
    }
}

private struct AcademyPaperSection<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(title, systemImage: icon)
                .font(.headline.weight(.semibold))
                .foregroundStyle(AcademyPaper.ink)
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(AcademyPaper.ink)
        .tint(AcademyPaper.accent)
        .environment(\.colorScheme, .light)
    }
}

private struct AcademySessionView: View {
    private let language: AcademyLanguage
    private let disabled: Bool
    private let submit: (AcademyLesson, Bool, AcademySession) -> AcademyReview?
    private let daily: Bool
    private let saveCheckpoint: (AcademyDailyCheckpoint) -> Bool
    private let hasReview: (Int) -> Bool
    private let forget: (Int) -> Bool
    @Environment(\.dismiss) private var dismiss
    @State private var forgetID: Int?
    @State private var confirmForget = false
    @State private var forgetFailed = false
    @State private var session: AcademySession
    @State private var currentReview: AcademyReview?
    @State private var checkpointFailed = false
    @State private var originalLessons: [AcademyLesson]
    @State private var sessionRevision = UUID()
    @State private var confirmRestart = false
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion

    init(lessons: [AcademyLesson], startingAt: Int, language: AcademyLanguage,
         disabled: Bool, daily: Bool, checkpoint: AcademyDailyCheckpoint?,
         saveCheckpoint: @escaping (AcademyDailyCheckpoint) -> Bool,
         hasReview: @escaping (Int) -> Bool,
         forget: @escaping (Int) -> Bool, submit: @escaping (AcademyLesson, Bool, AcademySession) -> AcademyReview?) {
        self.language = language
        self.disabled = disabled
        self.submit = submit
        self.hasReview = hasReview
        self.forget = forget
        self.daily = daily
        self.saveCheckpoint = saveCheckpoint
        let restored = checkpoint.flatMap { AcademySession(lessons: lessons, checkpoint: $0) }
        let queue = restored ?? AcademySession(lessons: lessons, startingAt: startingAt)
        _currentReview = State(initialValue: restored == nil ? nil : checkpoint?.currentReview)
        _session = State(initialValue: queue)
        _originalLessons = State(initialValue: queue.lessons)
    }

    private func text(_ key: AcademySessionCopy.Key) -> String {
        AcademySessionCopy.text(key, locale: language.locale)
    }

    private func persist(_ proposed: AcademySession, review: AcademyReview?) -> Bool {
        guard daily else { return true }
        guard saveCheckpoint(proposed.checkpoint(review: review)) else {
            checkpointFailed = true
            return false
        }
        return true
    }

    private func advance() {
        guard session.canAdvance else { return }
        var proposed = session
        proposed.advance()
        guard persist(proposed, review: nil) else { return }
        withAnimation(systemReduceMotion || appReduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85)) {
            let wasFinished = session.finished
            session = proposed
            currentReview = nil
            if !wasFinished && session.finished { NativeProductMetrics().record(.academySummaryViewed) }
        }
    }

    var body: some View {
        Group {
            if let lesson = session.current {
                AcademyLessonView(lesson: lesson, language: language, disabled: disabled,
                                  position: session.position + 1, total: session.lessons.count,
                                  nextTitle: text(session.position + 1 == session.lessons.count ? .finish : .next),
                                  next: advance, correctFirst: session.correctFirst[session.position],
                                  initialReview: currentReview) { isCorrect in
                    guard session.current?.id == lesson.id, !session.canAdvance else { return nil }
                    var proposed = session
                    guard proposed.recordSavedAnswer(correct: isCorrect),
                          let review = submit(lesson, isCorrect, proposed) else { return nil }
                    session = proposed
                    currentReview = review
                    if session.answeredCount == 1 { NativeProductMetrics().record(.academySessionStarted) }
                    if session.answeredCount == session.lessons.count { NativeProductMetrics().record(.academySessionCompleted) }
                    return review
                }
                .id("\(sessionRevision.uuidString)-\(lesson.id)")
                .transition(systemReduceMotion || appReduceMotion ? .identity : .opacity)
            } else {
                NativeProductCanvas {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(alignment: .center, spacing: 12) {
                            NativeVekCompanion(mood: session.correctCount == session.answeredCount && session.answeredCount > 0 ? .complete : .review)
                            Text(text(.summary)).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                        }
                        ProgressView(value: Double(session.correctCount), total: Double(max(1, session.lessons.count)))
                            .tint(VEKAIDTheme.accessibleAccent)
                        Text(text(.score)).font(.headline)
                        Text("\(session.correctCount.formatted(.number.locale(Locale(identifier: language.locale)))) / \(session.answeredCount.formatted(.number.locale(Locale(identifier: language.locale))))")
                            .font(.largeTitle.bold().monospacedDigit())
                            .accessibilityIdentifier("academy-session-score")
                        if !session.wrongIDs.isEmpty {
                            Button(text(.retry)) {
                                let wrong = session.lessons.filter { session.wrongIDs.contains($0.id) }
                                let proposed = AcademySession(lessons: wrong)
                                guard persist(proposed, review: nil) else { return }
                                session = proposed
                                currentReview = nil
                                sessionRevision = UUID()
                            }
                            .vekaidSystemAction(emphasis: .primary)
                            .accessibilityIdentifier("academy-session-retry")
                        }
                        Button(text(.restart)) { restart() }
                            .vekaidSystemAction(emphasis: .secondary)
                            .accessibilityIdentifier("academy-session-restart")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .navigationTitle(text(.summary))
                .navigationBarTitleDisplayMode(.inline)
                .accessibilityIdentifier("academy-session-summary")
            }
        }
        .toolbar {
            if !session.finished {
                #if os(iOS) && canImport(ActivityKit)
                if #available(iOS 16.2, *), Bundle.main.object(forInfoDictionaryKey: "NSSupportsLiveActivities") as? Bool == true {
                    ToolbarItem(placement: .primaryAction) {
                        AcademyLiveControl(answered: session.answeredCount, total: session.lessons.count,
                                           french: language.locale == "fr")
                    }
                }
                #endif
                ToolbarItem(placement: .primaryAction) {
                    Button { confirmRestart = true } label: { Image(systemName: "arrow.counterclockwise") }
                        .accessibilityLabel(text(.restart))
                        .accessibilityIdentifier("academy-session-restart-active")
                }
                if let current = session.current, hasReview(current.id) {
                    ToolbarItem(placement: .primaryAction) {
                        Button { forgetID = current.id; confirmForget = true } label: {
                            Image(systemName: "eraser")
                        }
                        .accessibilityLabel(language.locale == "fr" ? "Marquer non étudiée" : "Mark not studied")
                        .accessibilityIdentifier("academy-forget-current")
                        .disabled(disabled)
                    }
                }
            }
        }
        .confirmationDialog(language.locale == "fr" ? "Marquer cette fiche non étudiée ?" : "Mark this card not studied?",
                            isPresented: $confirmForget,
                            titleVisibility: .visible) {
            Button(language.locale == "fr" ? "Effacer cette réponse" : "Clear this answer", role: .destructive) {
                guard let id = forgetID else { return }
                forgetID = nil
                if forget(id) { dismiss() } else { forgetFailed = true }
            }
            Button(language.locale == "fr" ? "Annuler" : "Cancel", role: .cancel) { forgetID = nil }
        } message: {
            Text(language.locale == "fr" ? "Seule cette fiche sera remise à zéro. Les autres réponses et certifications seront conservées." : "Only this card is reset. Other answers and certifications are preserved.")
        }
        .alert(language.locale == "fr" ? "Enregistrement impossible" : "Could not save", isPresented: $forgetFailed) {
            Button("OK", role: .cancel) {}
        }
        .onAppear {
            if daily { _ = persist(session, review: currentReview) }
        }
        .alert(text(.checkpointFailed), isPresented: $checkpointFailed) {
            Button("OK", role: .cancel) {}
        }
        .alert(text(.restart), isPresented: $confirmRestart) {
            Button(text(.restart)) { restart() }
            Button(language.locale == "fr" ? "Annuler" : "Cancel", role: .cancel) {}
        } message: {
            Text(language.locale == "fr" ? "Reprendre cette série depuis le début sans effacer les fiches enregistrées." : "Restart this question set without erasing saved reviews.")
        }
    }

    private func restart() {
        let proposed = AcademySession(lessons: originalLessons)
        guard persist(proposed, review: nil) else { return }
        session = proposed
        currentReview = nil
        sessionRevision = UUID()
    }
}

private struct AcademyLessonView: View {
    let lesson: AcademyLesson
    let language: AcademyLanguage
    let disabled: Bool
    let position: Int
    let total: Int
    let nextTitle: String
    let next: () -> Void
    let submit: (Bool) -> AcademyReview?
    let correctFirst: Bool
    @State private var review: AcademyReview?
    @State private var selectedAnswer: Bool?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    @State private var saveFailed = false
    @State private var captureNotice: NativeExpansionCopy.Key?
    @AccessibilityFocusState private var resultFocused: Bool

    init(lesson: AcademyLesson, language: AcademyLanguage, disabled: Bool, position: Int,
         total: Int, nextTitle: String, next: @escaping () -> Void,
         correctFirst: Bool, initialReview: AcademyReview?, submit: @escaping (Bool) -> AcademyReview?) {
        self.lesson = lesson
        self.language = language
        self.disabled = disabled
        self.position = position
        self.total = total
        self.nextTitle = nextTitle
        self.next = next
        self.correctFirst = correctFirst
        self.submit = submit
        _review = State(initialValue: initialReview)
        _selectedAnswer = State(initialValue: initialReview?.correct)
    }

    var body: some View {
        NativeProductCanvas {
            VStack(alignment: .leading, spacing: 8) {
                Text(AcademySessionCopy.text(.question, locale: language.locale) +
                     " \(position.formatted(.number.locale(Locale(identifier: language.locale)))) / \(total.formatted(.number.locale(Locale(identifier: language.locale))))")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("academy-question-progress")
                ProgressView(value: Double(position - (review == nil ? 1 : 0)), total: Double(total))
                    .tint(VEKAIDTheme.accessibleAccent)
            }
            VStack(alignment: .leading, spacing: 0) {
                AcademyPaperSection(title: language.text("Comprendre"), icon: "book") {
                    Text(lesson.topic).font(.subheadline).foregroundStyle(.secondary)
                    Text(lesson.explanation).font(.body).lineSpacing(6).textSelection(.enabled)
                    let terms = NativeCodeIntelligence.learningGlossaryEntries(lesson.explanation + " " + lesson.question, locale: language.locale)
                    if !terms.isEmpty {
                        DisclosureGroup(NativeCodeRuleBook.text("Termes à connaître", "Terms to know", locale: language.locale)) {
                            ForEach(terms) { term in
                                NavigationLink {
                                    NativeGlossaryDestination(locale: language.locale, term: term.term)
                                } label: { Text(verbatim: term.definition).font(.subheadline) }
                            }
                        }
                    }
                }
                Divider().overlay(AcademyPaper.border)
                AcademyPaperSection(title: language.text("Vérifier"), icon: "questionmark.circle") {
                    Text(lesson.question).font(.title2.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("academy-question-prompt")
                    VStack(spacing: 8) {
                        ForEach(correctFirst ? [true, false] : [false, true], id: \.self) { correct in
                            Button {
                                guard review == nil, !disabled, !saveFailed else { return }
                                let result = submit(correct)
                                withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.8)) {
                                    selectedAnswer = result == nil ? nil : correct
                                    review = result
                                    saveFailed = result == nil
                                }
                                resultFocused = true
                            } label: {
                                HStack(alignment: .center, spacing: 12) {
                                    Image(systemName: review == nil ? "circle" : (correct ? "checkmark.circle.fill" : (selectedAnswer == correct ? "xmark.circle.fill" : "circle")))
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(review == nil ? AcademyPaper.muted : (correct ? AcademyPaper.correct : (selectedAnswer == correct ? AcademyPaper.incorrect : AcademyPaper.muted)))
                                        .accessibilityHidden(true)
                                    Text(correct ? lesson.correct : lesson.incorrect)
                                        .font(.body.weight(.medium))
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                                .foregroundStyle(AcademyPaper.ink)
                                .vekaidConcentricSurface(
                                    selectedAnswer == correct ? AcademyPaper.selected : AcademyPaper.answerSurface,
                                    fallbackRadius: 15,
                                    border: review != nil && (correct || selectedAnswer == correct)
                                        ? (correct ? AcademyPaper.correct : AcademyPaper.incorrect) : nil
                                )
                            }
                            .buttonStyle(NativeEditorialPressStyle(dimsDisabled: review == nil))
                            .accessibilityLabel(correct ? lesson.correct : lesson.incorrect)
                            .accessibilityIdentifier(correct ? "academy-answer-correct" : "academy-answer-incorrect")
                            .accessibilityAddTraits(selectedAnswer == correct ? [.isSelected] : [])
                            .disabled(review != nil || disabled || saveFailed)
                        }
                    }
                    .padding(VEKAIDNestedGeometry.academyAnswerInset)
                    .vekaidConcentricContainer(radius: VEKAIDNestedGeometry.academyAnswerGroupRadius)
                    .background(AcademyPaper.border.opacity(0.10),
                                in: RoundedRectangle(cornerRadius: VEKAIDNestedGeometry.academyAnswerGroupRadius, style: .continuous))
                    if let review {
                        HStack(alignment: .top, spacing: 10) {
                            NativeVekCompanion(mood: review.correct ? .success : .review, size: 44)
                            VStack(alignment: .leading, spacing: 7) {
                                Label(review.correct ? lesson.correct : language.text("À revoir aujourd’hui."),
                                      systemImage: review.correct ? "checkmark.circle" : "arrow.clockwise")
                                if !review.correct { Text(lesson.correct) }
                                if review.correct {
                                    let days = Int(review.due.timeIntervalSince(review.reviewedAt) / 86_400)
                                    let label = language.label("Correct. Prochaine révision dans {n} jour(s).", numbers: [days])
                                    // Native translations (lot 2c) cover this sentence: show it, not only a date.
                                    let sentenceKey = "Correct. Prochaine révision dans {n} jour(s)."
                                    let translated = language.text(sentenceKey) != sentenceKey
                                    if language.locale == "fr" || translated {
                                        Text(label).foregroundStyle(.secondary)
                                    } else {
                                        Label(review.due.formatted(.dateTime.day().month().year()
                                            .locale(Locale(identifier: language.locale))), systemImage: "calendar.badge.clock")
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AcademyPaper.canvas, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(review.correct ? AcademyPaper.correct : AcademyPaper.ink)
                        .transition(reduceMotion ? .identity : .move(edge: .bottom).combined(with: .opacity))
                        .accessibilityElement(children: .combine)
                        .accessibilityFocused($resultFocused)
                        Button(nextTitle, action: next)
                            .vekaidSystemAction(emphasis: .primary)
                            .environment(\.colorScheme, .dark)
                            .accessibilityIdentifier("academy-session-next")
                    }
                    if saveFailed || disabled {
                        Text(language.text("Enregistrement impossible. Réessaie."))
                            .accessibilityFocused($resultFocused)
                    }
                }
                Divider().overlay(AcademyPaper.border)
                AcademyPaperSection(title: language.text("Pratiquer"), icon: "terminal") {
                    Text(lesson.practice).lineSpacing(5).textSelection(.enabled)
                    Button {
                        do {
                            let source = lesson.reference?.absoluteString ?? lesson.source
                            let result = try NativeWorkspaceCapture.capture(id: "academy-\(lesson.id)", title: lesson.title,
                                body: ["Academy · \(lesson.id)", language.locale, source, lesson.explanation, lesson.practice].joined(separator: "\n\n"))
                            captureNotice = result == .saved ? .captured : .duplicate
                        } catch NativeWorkspaceCapture.Conflict.inTrash { captureNotice = .inTrash }
                        catch { captureNotice = .saveError }
                    } label: {
                        Label(NativeExpansionCopy.text(.capture, language.locale), systemImage: "bookmark")
                    }
                    .accessibilityIdentifier("academy-capture-note")
                    NavigationLink {
                        NativeLessonEvidenceView(lessonID: lesson.id, title: lesson.title, practice: lesson.practice,
                                                 language: NativeShellLocale.resolve(language.locale, systemIdentifier: language.locale))
                    } label: {
                        Label(NativeExpansionCopy.text(.lessonProof, language.locale), systemImage: "checkmark.seal")
                    }
                    .accessibilityIdentifier("academy-document-practice")
                    if let captureNotice { Text(NativeExpansionCopy.text(captureNotice, language.locale)).font(.footnote) }
                }
                Divider().overlay(AcademyPaper.border)
                AcademyPaperSection(title: language.text("Source"), icon: "link") {
                    if let url = lesson.reference {
                        Link(destination: url) {
                            Label(url.host ?? url.absoluteString, systemImage: "arrow.up.right.square")
                        }
                        Text(language.text("Questions originales non officielles.")).foregroundStyle(.secondary)
                    } else if lesson.source == "native-practice" {
                        Text(language.text("Questions originales non officielles.")).foregroundStyle(.secondary)
                    } else {
                        Text(language.text("Source : référentiel universel VEKAID, 25/11/2026 ; exercices pédagogiques complémentaires."))
                            .foregroundStyle(.secondary)
                    }
                    if lesson.source == "machine" {
                        Text(language.text("Traduction automatique"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    if lesson.source == "fallback" { Text(language.text("Certaines fiches restent en français.")).foregroundStyle(.secondary) }
                }
            }
            .background {
                ZStack {
                    AcademyPaper.canvas
                    VEKAIDSurfaceTexture(paper: true)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .foregroundStyle(AcademyPaper.ink)
            .environment(\.colorScheme, .light)
        }
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        // The answer is felt as well as read: success when right, a gentle warning to review.
        .vekaidAnswerFeedback(correct: review?.correct)
    }
}

/// An optional local plan for any domain, without replacing career templates or past progress.
private struct AcademyPersonalPlan<LessonDestination: View>: View {
    let language: AcademyLanguage
    let domains: [AcademyPracticeDomain]
    let certifications: [AcademyCertification]
    @Binding var progress: AcademyProgress
    let destination: (AcademyLesson, [AcademyLesson]) -> LessonDestination
    @AppStorage private var goal: String
    @AppStorage private var domainID: String
    @AppStorage private var minutes: Int

    init(language: AcademyLanguage, domains: [AcademyPracticeDomain], certifications: [AcademyCertification], progress: Binding<AcademyProgress>, @ViewBuilder destination: @escaping (AcademyLesson, [AcademyLesson]) -> LessonDestination) {
        self.language = language
        self.domains = domains
        self.certifications = certifications
        self._progress = progress
        self.destination = destination
        _goal = AppStorage(wrappedValue: "", NativeAccounts.storageKey(NativeAccounts.personalPlanGoalKey))
        _domainID = AppStorage(wrappedValue: "", NativeAccounts.storageKey(NativeAccounts.personalPlanDomainKey))
        _minutes = AppStorage(wrappedValue: 15, NativeAccounts.storageKey(NativeAccounts.personalPlanMinutesKey))
    }

    private func tr(_ fr: String, _ en: String) -> String { language.locale == "fr" ? fr : en }
    private var selected: AcademyPracticeDomain? { domains.first { $0.id == domainID } }
    private var size: Int { AcademyPracticeBank.personalizedSessionSize(minutes: minutes, level: "") }

    var body: some View {
        AcademyPaperList {
            Section(tr("Ton objectif", "Your goal")) {
                TextField(tr("Ex. devenir développeur iOS", "E.g. become an iOS developer"), text: Binding(get: { goal }, set: { goal = String($0.prefix(160)) }))
                    .accessibilityIdentifier("academy-personal-goal")
                Picker(tr("Domaine à travailler", "Topic to study"), selection: $domainID) {
                    Text(tr("Choisir", "Choose")).tag("")
                    ForEach(domains) { domain in Text(domain.title(language)).tag(domain.id) }
                }
                Picker(tr("Temps disponible", "Available time"), selection: $minutes) {
                    ForEach([5, 10, 15, 30], id: \.self) { value in Text("\(value) min").tag(value) }
                }
                Text(tr("Ce parcours est enregistré dans ton espace. Le domaine sélectionné détermine les ressources ; le texte de l’objectif est ton repère personnel, pas une recherche web automatique.", "This plan is saved in your space. The selected topic determines resources; your goal text is a personal reminder, not an automatic web search."))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if let domain = selected {
                let session = AcademyPracticeBank.mixed(lessons: domain.questions, progress: progress, limit: size)
                Section(tr("Ta prochaine session", "Your next session")) {
                    let studied = domain.questions.filter { progress.reviews[$0.id] != nil }.count
                    LabeledContent(tr("Fiches étudiées", "Cards studied"), value: "\(studied)/\(domain.questions.count)")
                    if let first = session.first {
                        NavigationLink { destination(first, session) } label: {
                            Label(tr("Commencer la session", "Start session") + " · \(session.count)", systemImage: "play.fill")
                        }
                        Text(tr("Exercice concret", "Practical exercise")).font(.headline)
                        Text(first.practice).textSelection(.enabled)
                        Text(tr("Conserve une preuve de ce que tu as réalisé dans Travail ou dans ton portfolio.", "Keep evidence of what you accomplish in Work or in your portfolio.")).font(.footnote)
                    }
                }
                Section(tr("Ressources officielles du catalogue", "Official catalogue resources")) {
                    let matches = certifications.filter { AcademyPracticeBank.relatedDomains(for: $0).contains(domain.id) }
                    if matches.isEmpty {
                        Text(tr("Aucune ressource associée à ce domaine pour le moment.", "No linked resource for this topic yet."))
                    }
                    ForEach(matches) { resource in
                        Link(destination: resource.preparationURL ?? resource.url) {
                            Label(resource.name, systemImage: "arrow.up.right.square")
                        }
                    }
                    Text(tr("Vérifie les conditions et le prix sur le site officiel. Aucun achat dans ce parcours.", "Check requirements and pricing on the official site. No purchase is made by this plan."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(tr("Mon parcours", "My learning plan"))
    }
}

private struct AcademyCareerView<LessonDestination: View>: View {
    let items: [AcademyCareer]
    let language: AcademyLanguage
    @Binding var progress: AcademyProgress
    @Binding var preferredCareerID: Int
    let certifications: [AcademyCertification]
    var practiceDomains: [AcademyPracticeDomain] = []
    let destination: (AcademyLesson, [AcademyLesson]) -> LessonDestination

    private var fr: Bool { language.locale == "fr" }
    private var ordered: [AcademyCareer] {
        items.filter { $0.id == preferredCareerID } + items.filter { $0.id != preferredCareerID }
    }

    var body: some View {
        AcademyPaperList {
            Section(language.text("Choisir un objectif professionnel")) {
                ForEach(ordered) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            preferredCareerID = preferredCareerID == item.id ? -1 : item.id
                        } label: {
                            Label(preferredCareerID == item.id ? (fr ? "Mon objectif actuel" : "My current goal") : (fr ? "Choisir cet objectif" : "Choose this goal"),
                                  systemImage: preferredCareerID == item.id ? "checkmark.circle.fill" : "circle")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("academy-career-select-\(item.id)")
                        Text(language.text(item.name)).font(.headline)
                        Text(language.text(item.skills)).font(.subheadline).foregroundStyle(.secondary)
                        Text(language.text(item.practice))
                        NavigationLink {
                            lessons(for: item)
                        } label: {
                            Label(language.text("Explorer les cours"), systemImage: "books.vertical")
                        }
                        .accessibilityIdentifier("academy-career-open-\(item.id)")
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .navigationTitle(language.text("Parcours métiers"))
    }

    private func lessons(for item: AcademyCareer) -> some View {
        AcademyPaperList {
            Section(language.text("Pratiquer")) {
                Text(language.text(item.practice))
            }
            Section(fr ? "Ressources liées à cet objectif" : "Resources for this goal") {
                let ids = AcademyPracticeBank.careerDomains(item.id)
                let matches = certifications.filter { !ids.isDisjoint(with: AcademyPracticeBank.relatedDomains(for: $0)) }
                Text(fr ? "Sélection à partir du catalogue existant. Vérifie les conditions et le prix sur le site officiel." : "Selected from the existing catalogue. Check the official website for terms and price.")
                    .font(.footnote).foregroundStyle(.secondary)
                if matches.isEmpty { Text(fr ? "Aucune ressource associée pour le moment." : "No linked resources yet.") }
                ForEach(matches) { resource in
                    Link(destination: resource.preparationURL ?? resource.url) {
                        Label(resource.name, systemImage: "arrow.up.right.square")
                    }
                }
            }
            Section(language.text("Explorer les cours")) {
                let ids = AcademyPracticeBank.careerDomains(item.id)
                let lessons = AcademyCareerCurriculum.lessons(for: item, in: language) + practiceDomains.filter { ids.contains($0.id) }.flatMap(\.questions)
                let mix = AcademyPracticeBank.mixed(lessons: lessons, progress: progress, limit: 20)
                if let first = mix.first {
                    NavigationLink { destination(first, mix) } label: {
                        Label(language.locale == "fr" ? "Entraînement mixte · 20 questions maximum" : "Mixed practice · up to 20 questions", systemImage: "play.fill")
                    }
                }
                if lessons.isEmpty { Text(language.text("Aucun résultat")).foregroundStyle(.secondary) }
                ForEach(lessons) { lesson in
                    NavigationLink {
                        destination(lesson, lessons)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(lesson.title).font(.headline)
                            Text(lesson.topic).font(.caption.weight(.semibold))
                                .foregroundStyle(AcademyPaper.accent)
                            // Progress at a glance (refinement lot 4): the state also has a shape, not only words.
                            let studied = progress.reviews[lesson.id] != nil
                            Label(language.text(studied ? "Déjà étudiée" : "À découvrir"),
                                  systemImage: studied ? "checkmark.circle.fill" : "circle.dashed")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityIdentifier("academy-career-lesson-\(lesson.id)")
                }
            }
        }
        .navigationTitle(language.text(item.name))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AcademyCertificationView<LessonDestination: View>: View {
    enum Filter: String, CaseIterable {
        case all, free, course, verify, paid
        var title: String {
            switch self {
            case .all: return "Toutes les ressources"
            case .free: return "Qualifications et badges gratuits"
            case .course: return "Cours et labs gratuits"
            case .verify: return "À vérifier"
            case .paid: return "Préparation gratuite, examen payant"
            }
        }
        func matches(_ type: String) -> Bool {
            switch self {
            case .all: return true
            case .free: return ["certification", "qualification", "badge"].contains(type)
            default: return rawValue == type
            }
        }
    }

    let index: AcademyIndex
    let language: AcademyLanguage
    @Binding var progress: AcademyProgress
    let disabled: Bool
    let save: (AcademyProgress) -> Bool
    var practiceDomains: [AcademyPracticeDomain] = []
    let destination: (AcademyLesson, [AcademyLesson]) -> LessonDestination
    @State private var filter = Filter.all
    @State private var query = ""
    // Freeze the result list while editing so row changes cannot disrupt keyboard input.
    @State private var appliedQuery = ""
    @FocusState private var searchFocused: Bool
    @State private var saveFailed = false
    private var filtered: [AcademyCertification] {
        index.certifications.filter { item in
            filter.matches(item.type) && language.matches(appliedQuery, in: [item.id, item.name, item.domain, item.query,
                                                         item.note, language.text(item.note)])
        }.sorted { ($0.priority, $0.id) < ($1.priority, $1.id) }
    }

    var body: some View {
        AcademyPaperList {
            Section {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    let prompt = language.text("Rechercher une certification")
                    TextField(prompt, text: $query)
                        .accessibilityLabel(Text(prompt))
                        .accessibilityIdentifier("academy-certification-search")
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .focused($searchFocused)
                        .onSubmit {
                            appliedQuery = query
                            searchFocused = false
                        }
                        .onChange(of: searchFocused) { focused in
                            if !focused { appliedQuery = query }
                        }
                        .onChange(of: query) { value in
                            // Only a cleared field applies at once; edits apply on submit or when focus
                            // leaves, even if the focus state lags behind the first keystroke.
                            if !searchFocused && value.isEmpty { appliedQuery = value }
                        }
                }
                .frame(minHeight: 44)
                Text(language.text("Vérifie les conditions officielles avant inscription. Aucun paiement requis pour utiliser ce répertoire."))
                Text(index.certificationChecked).font(.caption).foregroundStyle(.secondary)
                Picker(language.text("Type"), selection: $filter) {
                    ForEach(Filter.allCases, id: \.self) { option in Text(language.text(option.title)).tag(option) }
                }
                NativeUXCount(value: filtered.count, total: index.certifications.count,
                              locale: Locale(identifier: language.locale))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AcademyPaper.muted)
                    .accessibilityLabel(language.text("Formations, badges et certifications"))
                    .accessibilityIdentifier("academy-certification-result-count")
            }
            Section {
                if filtered.isEmpty {
                    HStack(alignment: .center, spacing: 12) {
                        NativeVekCompanion(mood: .searching, size: 48)
                        VStack(alignment: .leading, spacing: 8) {
                            Text(language.text("Aucun résultat")).foregroundStyle(.secondary)
                            if !appliedQuery.isEmpty || filter != .all {
                                Button(NativeReleaseQualityCopy.text(.clearFilters, language.locale)) {
                                    searchFocused = false
                                    query = ""
                                    appliedQuery = ""
                                    filter = .all
                                }
                                .vekaidSystemAction(emphasis: .quiet)
                                .accessibilityIdentifier("academy-certification-reset-empty")
                            }
                        }
                    }
                }
                ForEach(filtered) { item in
                    card(item)
                    revisionRow(item)
                }
                if saveFailed { Text(language.text("Enregistrement impossible. Réessaie.")) }
            } header: {
                Text(language.text("Formations, badges et certifications")).font(.headline).foregroundStyle(AcademyPaper.ink)
            }
        }
        .navigationTitle(language.text("Certification Center"))
    }

    private func card(_ item: AcademyCertification) -> some View {
        let types = [
            "certification": "Certification gratuite", "qualification": "Qualification pratique",
            "badge": "Badge / attestation de cours", "course": "Cours ou lab gratuit",
            "verify": "Conditions à vérifier", "paid": "Examen payant"
        ]
        return VStack(alignment: .leading, spacing: 9) {
            Text(item.name).font(.headline)
            Text(language.text(types[item.type] ?? "Conditions à vérifier"))
                .font(.caption).foregroundStyle(.secondary)
            Text("\(language.text("Priorité")) \(item.priority.formatted(.number.locale(Locale(identifier: language.locale))))")
                .font(.caption).foregroundStyle(.secondary)
            Text(language.text(item.note))
            Link(destination: item.url) {
                Label(language.text(item.linkKind == "catalogue" ? "Ouvrir le catalogue officiel" : "Ouvrir la formation officielle"),
                      systemImage: "arrow.up.right.square")
            }
            if let preparation = item.preparationURL {
                Link(destination: preparation) {
                    Label(language.text("Ouvrir la formation officielle"), systemImage: "book")
                }.accessibilityIdentifier("academy-certification-training-\(item.id)")
            }
            if let guide = item.studyGuideURL {
                Link(destination: guide) {
                    Label(language.officialExamGuide, systemImage: "list.bullet.clipboard")
                }.accessibilityIdentifier("academy-certification-study-guide-\(item.id)")
            }
            ShareLink(item: item.url)
            Picker(language.text("Progression"), selection: status(for: item.id)) {
                ForEach(AcademyCertificationStatus.allCases, id: \.self) { state in
                    Text(language.text(state.label)).tag(state)
                }
            }
            .disabled(disabled || saveFailed)
            .accessibilityLabel(Text(language.text("Progression") + " " + item.name))
        }
        .buttonStyle(.borderless)
        .padding(.vertical, 6)
    }

    // A real list-row navigation link, separate from the card's progress picker and share link.
    @ViewBuilder private func revisionRow(_ item: AcademyCertification) -> some View {
        let domainIDs = AcademyPracticeBank.relatedDomains(for: item)
        let related = AcademyCertificationPractice.lessons(for: item, in: language) +
            practiceDomains.filter { domainIDs.contains($0.id) }.flatMap(\.questions)
        if related.isEmpty {
            // There may be an official link, but no matching lesson in Academy's own library.
            Label(language.text("Aucun résultat"), systemImage: "book.closed")
                .font(.caption).foregroundStyle(.secondary)
                .accessibilityLabel(language.text("Réviser dans Academy") + " : " + language.text("Aucun résultat"))
        } else {
            NavigationLink {
                AcademyPaperList {
                    Section {
                        Text(item.name).font(.headline)
                        Text(language.text("Questions originales non officielles.")).foregroundStyle(.secondary)
                        Text(language.locale == "fr" ? "Ces fiches complètent les bases du domaine, mais ne remplacent pas le programme officiel de l’examen. Les questions ne sont ni officielles ni issues d’un examen réel." : "These cards complement domain fundamentals, but do not replace the official exam objectives. Questions are neither official nor taken from a real exam.").font(.footnote)
                        let mix = AcademyPracticeBank.mixed(lessons: related, progress: progress, limit: 20)
                        if let first = mix.first {
                            NavigationLink { destination(first, mix) } label: {
                                Label(language.locale == "fr" ? "Quiz mixte · jusqu’à 20 questions" : "Mixed quiz · up to 20 questions", systemImage: "play.fill")
                            }
                            .accessibilityIdentifier("academy-certification-mixed-\(item.id)")
                        }
                    }
                    Section(language.text("Fiche pédagogique")) {
                        ForEach(related) { lesson in
                            NavigationLink {
                                destination(lesson, related)
                            } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(lesson.title).font(.headline)
                                    Text(lesson.topic).font(.subheadline)
                                    Text(language.text(progress.reviews[lesson.id] != nil ? "Déjà étudiée" : "À découvrir"))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .accessibilityIdentifier("academy-certification-lesson-\(lesson.id)")
                        }
                    }
                }
                .navigationTitle(language.text("Réviser dans Academy"))
                .navigationBarTitleDisplayMode(.inline)
            } label: {
                Label(language.text("Réviser dans Academy"), systemImage: "books.vertical")
            }
            .accessibilityIdentifier("academy-certification-review-\(item.id)")
        }
    }

    private func status(for id: String) -> Binding<AcademyCertificationStatus> {
        Binding {
            progress.certifications[id] ?? .todo
        } set: { value in
            var next = progress
            next.certifications[id] = value
            saveFailed = !save(next)
        }
    }
}

private struct AcademyRoadmapView<PracticeDestination: View>: View {
    let language: AcademyLanguage
    @Binding var progress: AcademyProgress
    let disabled: Bool
    let save: (AcademyProgress) -> Bool
    @State private var failed = false
    @State private var expanded: Int?
    @State private var remaining = false
    @State private var showOriginalDates = false
    let practice: [AcademyLesson]
    let destination: (AcademyLesson, [AcademyLesson]) -> PracticeDestination

    // Only expose complete weekly pairs supplied by the installed question pack.
    private func weeklyPair(_ week: AcademyRoadmap.Week) -> [AcademyLesson] {
        guard (1...12).contains(week.id) else { return [] }
        let start = 7000 + (week.id - 1) * 2
        let pair = [start, start + 1].compactMap { id in practice.first(where: { $0.id == id }) }
        return pair.count == 2 ? pair : []
    }

    private func pendingScenarios(_ week: AcademyRoadmap.Week) -> [AcademyLesson] {
        weeklyPair(week).filter { progress.reviews[$0.id]?.correct != true }
    }

    @ViewBuilder private func scenarios(for week: AcademyRoadmap.Week) -> some View {
        let pending = pendingScenarios(week)
        let pair = remaining ? pending : weeklyPair(week)
        if let first = pending.first ?? pair.first {
            let passed = 2 - pending.count
            NavigationLink {
                destination(first, pair)
            } label: {
                NativeProductRoute(title: tr("Mises en situation", "Practice scenarios") + " · \(passed)/2",
                                   icon: "person.2", detail: pair.map(\.title).joined(separator: " · "))
            }
            .accessibilityIdentifier("academy-week-scenarios-\(week.id)")
        }
    }
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion

    private func tr(_ fr: String, _ en: String) -> String { language.locale == "fr" ? fr : en }

    private func weekPlan(_ week: AcademyRoadmap.Week) -> String {
        var lines = ["VEKAID Academy · " + tr("Semaine", "Week") + " \(week.id) · " + week.title]
        for (heading, items) in [(tr("Formations", "Courses"), week.courses),
                                 (tr("Pratique et bilan", "Practice and review"), week.practice)] {
            let selected = items.filter { !remaining || progress.certifications[$0.id] != .done }
            guard !selected.isEmpty else { continue }
            lines.append("\n" + heading)
            for item in selected {
                let mark = progress.certifications[item.id] == .done ? "[x] " : "[ ] "
                lines.append(mark + item.title)
                if let url = item.url { lines.append(url.absoluteString) }
            }
        }
        let exercises = remaining ? pendingScenarios(week) : weeklyPair(week)
        if !exercises.isEmpty {
            lines.append("\n" + tr("Mises en situation", "Practice scenarios"))
            for exercise in exercises {
                let mark = progress.reviews[exercise.id]?.correct == true ? "[x] " : "[ ] "
                lines.append(mark + exercise.title)
            }
        }
        return lines.joined(separator: "\n")
    }

    private var nextAction: (week: AcademyRoadmap.Week, title: String, url: URL?)? {
        for week in AcademyRoadmap.weeks {
            if let item = (week.courses + week.practice).first(where: { progress.certifications[$0.id] != .done }) {
                return (week, item.title, item.url)
            }
            if let exercise = pendingScenarios(week).first {
                return (week, exercise.title, nil)
            }
        }
        return nil
    }

    var body: some View {
        ScrollViewReader { proxy in
        AcademyPaperList {
            Section {
                meter(tr("Formations et ressources", "Courses and resources"), AcademyRoadmap.courses)
                meter(tr("Pratique et bilans", "Practice and review"), AcademyRoadmap.practice)
                Toggle(tr("Masquer les éléments terminés", "Hide completed items"), isOn: $remaining)
                Toggle(tr("Afficher les dates du programme initial", "Show original programme dates"), isOn: $showOriginalDates)
            } footer: {
                Text(tr("Commence à ton rythme, sans date de départ imposée. Objectif 0 € : choisis les modules gratuits. Cocher indique un travail terminé, pas une certification. Certains exercices nécessitent un équipement Apple.", "Start at your own pace, with no fixed start date. Target €0: choose free modules. A checkmark records completed work, not a certification. Some exercises require Apple equipment."))
                if language.locale != "fr" {
                    Text("The original programme titles and some resource links are in French.")
                }
            }
            Section(tr("Prochaine étape", "Next step")) {
                if let nextAction {
                    Text(tr("Semaine", "Week") + " \(nextAction.week.id) · " + nextAction.week.title)
                        .font(.caption).foregroundStyle(.secondary)
                    if let url = nextAction.url {
                        Link(destination: url) {
                            Label(nextAction.title, systemImage: "arrow.up.right")
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } else {
                        Text(nextAction.title).fixedSize(horizontal: false, vertical: true)
                    }
                    Button(tr("Ouvrir cette semaine", "Open this week")) {
                        expanded = nextAction.week.id
                        if systemReduceMotion || appReduceMotion {
                            proxy.scrollTo(nextAction.week.id, anchor: .top)
                        } else {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                proxy.scrollTo(nextAction.week.id, anchor: .top)
                            }
                        }
                    }
                    .accessibilityIdentifier("academy-roadmap-next")
                } else {
                    Label(tr("Tous les éléments sont cochés", "All items checked"), systemImage: "checkmark.circle")
                }
            }
            if disabled || failed {
                Text(tr("Sauvegarde indisponible. Les liens restent accessibles.", "Saving unavailable. Links remain accessible.")).foregroundStyle(.secondary)
            }
            ForEach(AcademyRoadmap.weeks) { week in
                Section {
                    DisclosureGroup(isExpanded: Binding(
                        get: { expanded == week.id },
                        set: { expanded = $0 ? week.id : nil }
                    )) {
                        let items = week.courses + week.practice
                        if remaining && AcademyRoadmap.count(items, in: progress) == items.count && pendingScenarios(week).isEmpty {
                            Label(tr("Tous les éléments sont cochés", "All items checked"), systemImage: "checkmark.circle")
                        } else {
                            ShareLink(item: weekPlan(week)) {
                                Label(remaining ? tr("Partager les tâches restantes", "Share remaining tasks") :
                                      tr("Partager la semaine et sa progression", "Share week and progress"),
                                      systemImage: "square.and.arrow.up")
                            }.buttonStyle(.borderless)
                        }
                        rows(tr("Formations", "Courses"), week.courses)
                        rows(tr("Pratique et bilan", "Practice and review"), week.practice)
                        scenarios(for: week)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(tr("Semaine", "Week") + " \(week.id)" + (showOriginalDates ? " · " + week.dates : ""))
                                .font(.caption).foregroundStyle(.secondary)
                            Text(week.title).font(.headline)
                            meter(tr("Cours", "Courses"), week.courses)
                            meter(tr("Pratique", "Practice"), week.practice)
                        }.padding(.vertical, 6)
                    }.accessibilityIdentifier("academy-week-\(week.id)")
                }.id(week.id)
            }
        }
        }
        .navigationTitle(tr("12 semaines", "12 weeks"))
        .onAppear {
            if expanded == nil {
                expanded = nextAction?.week.id
            }
        }
    }

    private func meter(_ name: String, _ items: [AcademyRoadmap.Item]) -> some View {
        let n = AcademyRoadmap.count(items, in: progress)
        return ProgressView(value: Double(n), total: Double(items.count)) {
            Text("\(name) · \(n)/\(items.count)").font(.subheadline.monospacedDigit())
        }
    }

    @ViewBuilder private func rows(_ name: String, _ items: [AcademyRoadmap.Item]) -> some View {
        let visible = items.filter { !remaining || progress.certifications[$0.id] != .done }
        if !visible.isEmpty {
            Text(name).font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(visible) { item in
                HStack(spacing: 8) {
                    let done = progress.certifications[item.id] == .done
                    Button {
                        var next = progress
                        next.certifications[item.id] = done ? .todo : .done
                        failed = !save(next)
                    } label: {
                        Image(systemName: done ? "checkmark.square.fill" : "square")
                            .font(.body.weight(.medium)).frame(width: 44, height: 44)
                    }
                    .buttonStyle(.borderless)
                    .disabled(disabled || failed)
                    .accessibilityLabel(Text(item.title))
                    .accessibilityValue(Text(done ? tr("Terminé", "Done") : tr("À faire", "To do")))
                    .accessibilityIdentifier("academy-check-\(item.id)")
                    if let url = item.url {
                        Link(destination: url) {
                            Text(item.title + " ↗").multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }.buttonStyle(.borderless).accessibilityIdentifier("academy-open-\(item.id)")
                    } else {
                        Text(item.title).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

