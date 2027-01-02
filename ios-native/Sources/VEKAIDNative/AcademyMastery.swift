import Foundation

/// Evidence-based Academy mastery, derived only from saved local reviews.
/// Levels describe practice evidence, never an official certification or exam readiness.
enum AcademyMastery {
    enum Level: String, Equatable {
        case discovery, fragile, consolidating, mastered
    }

    enum Reason: String, Equatable {
        case dueMistakes, profileFocus, coverageGap, consolidation, maintenance
    }

    struct Snapshot: Equatable, Identifiable {
        let domainID: String
        let total: Int
        let studied: Int
        let correct: Int
        let dueMistakes: Int
        let dueReviews: Int
        let strongestStreak: Int

        var id: String { domainID }
        var unseen: Int { max(0, total - studied) }
        var coverage: Double { total > 0 ? Double(studied) / Double(total) : 0 }
        var accuracy: Double { studied > 0 ? Double(correct) / Double(studied) : 0 }

        var level: Level {
            if studied == 0 { return .discovery }
            if coverage >= 0.8, accuracy >= 0.85, dueMistakes == 0 { return .mastered }
            if accuracy < 0.6 || (dueMistakes > 0 && coverage < 0.5) { return .fragile }
            return .consolidating
        }
    }

    struct Recommendation: Equatable {
        let snapshot: Snapshot
        let reason: Reason
    }

    static func snapshots(domains: [AcademyPracticeDomain], progress: AcademyProgress,
                          now: Date = Date()) -> [Snapshot] {
        domains.map { domain in
            let reviews = domain.questions.compactMap { progress.reviews[$0.id] }
            return Snapshot(
                domainID: domain.id,
                total: domain.questions.count,
                studied: reviews.count,
                correct: reviews.filter(\.correct).count,
                dueMistakes: reviews.filter { !$0.correct && $0.due <= now }.count,
                dueReviews: reviews.filter { $0.due <= now }.count,
                strongestStreak: reviews.map(\.streak).max() ?? 0
            )
        }
    }

    /// Deterministic next-domain choice: due mistakes first, then the learner's
    /// preferred domains, then coverage gaps, consolidation, and maintenance.
    /// Ties never depend on dictionary order or on the JSON pack order alone.
    static func recommendation(domains: [AcademyPracticeDomain], progress: AcademyProgress,
                               preferredDomainIDs: [String] = [],
                               now: Date = Date()) -> Recommendation? {
        let all = snapshots(domains: domains, progress: progress, now: now)
        guard !all.isEmpty else { return nil }
        var ranks: [String: Int] = [:]
        for (index, id) in preferredDomainIDs.enumerated() where ranks[id] == nil {
            ranks[id] = index
        }
        func rank(_ snapshot: Snapshot) -> Int { ranks[snapshot.domainID] ?? preferredDomainIDs.count + 100 }

        let dueMistakes = all.filter { $0.dueMistakes > 0 }
        if let best = dueMistakes.min(by: {
            if $0.dueMistakes != $1.dueMistakes { return $0.dueMistakes > $1.dueMistakes }
            if rank($0) != rank($1) { return rank($0) < rank($1) }
            if $0.coverage != $1.coverage { return $0.coverage < $1.coverage }
            return $0.domainID < $1.domainID
        }) {
            return Recommendation(snapshot: best, reason: .dueMistakes)
        }

        let focus = all.filter { ranks[$0.domainID] != nil && $0.level != .mastered }
        if let best = focus.min(by: {
            if $0.coverage != $1.coverage { return $0.coverage < $1.coverage }
            if $0.accuracy != $1.accuracy { return $0.accuracy < $1.accuracy }
            if rank($0) != rank($1) { return rank($0) < rank($1) }
            return $0.domainID < $1.domainID
        }) {
            return Recommendation(snapshot: best, reason: .profileFocus)
        }

        let unfinished = all.filter { $0.level != .mastered }
        if let best = unfinished.min(by: {
            if $0.coverage != $1.coverage { return $0.coverage < $1.coverage }
            if $0.accuracy != $1.accuracy { return $0.accuracy < $1.accuracy }
            if $0.unseen != $1.unseen { return $0.unseen > $1.unseen }
            return $0.domainID < $1.domainID
        }) {
            return Recommendation(
                snapshot: best,
                reason: unfinished.contains { $0.coverage < 0.5 } ? .coverageGap : .consolidation
            )
        }

        guard let best = all.min(by: {
            if $0.dueReviews != $1.dueReviews { return $0.dueReviews < $1.dueReviews }
            return $0.domainID < $1.domainID
        }) else { return nil }
        return Recommendation(snapshot: best, reason: .maintenance)
    }
}

/// Short FR/EN copy for the mastery card. Other Academy locales fall back to
/// English for this new card until a dedicated 16-language pass is authorised;
/// domain titles themselves stay in the learner's Academy language.
enum AcademyMasteryCopy {
    static func section(locale: String) -> String {
        locale == "fr" ? "Prochain domaine conseillé" : "Recommended next domain"
    }

    static func level(_ level: AcademyMastery.Level, locale: String) -> String {
        switch (level, locale == "fr") {
        case (.discovery, true): return "Découverte"
        case (.discovery, false): return "Discovery"
        case (.fragile, true): return "Fragile"
        case (.fragile, false): return "Fragile"
        case (.consolidating, true): return "Consolidation"
        case (.consolidating, false): return "Consolidating"
        case (.mastered, true): return "Maîtrisé en entraînement"
        case (.mastered, false): return "Mastered in practice"
        }
    }

    static func reason(_ reason: AcademyMastery.Reason, locale: String) -> String {
        switch (reason, locale == "fr") {
        case (.dueMistakes, true): return "Erreurs à réviser en priorité"
        case (.dueMistakes, false): return "Due mistakes first"
        case (.profileFocus, true): return "Aligné avec ton profil"
        case (.profileFocus, false): return "Aligned with your profile"
        case (.coverageGap, true): return "Domaine encore peu exploré"
        case (.coverageGap, false): return "Still little explored"
        case (.consolidation, true): return "À consolider"
        case (.consolidation, false): return "Worth consolidating"
        case (.maintenance, true): return "Entretien régulier"
        case (.maintenance, false): return "Regular maintenance"
        }
    }
}
