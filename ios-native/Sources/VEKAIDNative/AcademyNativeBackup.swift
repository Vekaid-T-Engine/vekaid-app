import Foundation

/// Deliberately separate from the Web snapshot and from the internal on-disk schema.
enum AcademyNativeBackup {
    static let maxBytes = 256 * 1024
    private static let format = "vekaid.academy.progress.backup"
    private static let version = 1

    private struct Header: Decodable { let format: String }
    private struct ReviewRow: Codable { let id: Int; let review: AcademyReview }
    private struct CertificationRow: Codable { let id: String; let status: AcademyCertificationStatus }
    private struct Archive: Codable {
        let format: String
        let version: Int
        let curriculum: String
        let reviews: [ReviewRow]
        let certifications: [CertificationRow]
    }

    struct Preview {
        let baseline: AcademyProgress
        let proposed: AcademyProgress
        let reviewAdditions: Int
        let keptReviews: Int
        let certificationAdditions: Int
        let keptCertifications: Int
        let isNative: Bool

        var hasChanges: Bool { reviewAdditions > 0 || certificationAdditions > 0 }

        /// Recheck the latest disk state before any write. Replays never rewrite the store.
        func commit(at target: URL) throws -> AcademyProgress {
            let current = try AcademyProgress.read(at: target)
            guard current == baseline else { throw AcademyWebImport.Rejection.changed }
            guard hasChanges else { return current }
            try proposed.write(at: target)
            return proposed
        }
    }

    static func encode(_ progress: AcademyProgress, catalogue: AcademyIndex) throws -> Data {
        try validate(progress)
        let archive = Archive(format: format, version: version, curriculum: catalogue.sourceCommit,
                              reviews: progress.reviews.keys.sorted().compactMap { id in
                                  progress.reviews[id].map { ReviewRow(id: id, review: $0) }
                              }, certifications: progress.certifications.keys.sorted().compactMap { id in
                                  progress.certifications[id].map { CertificationRow(id: id, status: $0) }
                              })
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(archive)
        guard bytes.count <= maxBytes else { throw AcademyWebImport.Rejection.size }
        return bytes
    }

    static func plan(_ data: Data, current: AcademyProgress, catalogue: AcademyIndex) throws -> Preview {
        guard !data.isEmpty, data.count <= AcademyWebImport.maxBytes else { throw AcademyWebImport.Rejection.size }
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(Header.self, from: data) else { throw AcademyWebImport.Rejection.format }
        guard header.format == format else {
            let web = try AcademyWebImport.plan(data, current: current, catalogue: catalogue)
            return Preview(baseline: web.baseline, proposed: web.proposed,
                           reviewAdditions: web.additions.count, keptReviews: web.keptCount,
                           certificationAdditions: 0, keptCertifications: 0, isNative: false)
        }

        guard data.count <= maxBytes else { throw AcademyWebImport.Rejection.size }
        guard let archive = try? decoder.decode(Archive.self, from: data), archive.version == version
        else { throw AcademyWebImport.Rejection.format }
        guard archive.curriculum == catalogue.sourceCommit else { throw AcademyWebImport.Rejection.curriculum }
        guard archive.reviews.count <= 1_000, archive.certifications.count <= 1_000
        else { throw AcademyWebImport.Rejection.malformed }

        var incoming = AcademyProgress()
        for row in archive.reviews {
            guard incoming.reviews.updateValue(row.review, forKey: row.id) == nil
            else { throw AcademyWebImport.Rejection.duplicate }
        }
        for row in archive.certifications {
            guard incoming.certifications.updateValue(row.status, forKey: row.id) == nil
            else { throw AcademyWebImport.Rejection.duplicate }
        }
        try validate(incoming)

        var proposed = current
        var reviewsAdded = 0, certificationsAdded = 0
        for (id, review) in incoming.reviews where current.reviews[id] == nil {
            proposed.reviews[id] = review
            reviewsAdded += 1
        }
        for (id, status) in incoming.certifications where current.certifications[id] == nil {
            proposed.certifications[id] = status
            certificationsAdded += 1
        }
        // Keep older local IDs, even if they aren't present in the current catalogue.
        guard proposed.reviews.count <= 1_000, proposed.certifications.count <= 1_000
        else { throw AcademyWebImport.Rejection.size }

        return Preview(baseline: current, proposed: proposed,
                       reviewAdditions: reviewsAdded, keptReviews: incoming.reviews.count - reviewsAdded,
                       certificationAdditions: certificationsAdded,
                       keptCertifications: incoming.certifications.count - certificationsAdded, isNative: true)
    }

    private static func validate(_ progress: AcademyProgress) throws {
        guard progress.schema == 1, progress.reviews.count <= 1_000,
              progress.certifications.count <= 1_000,
              progress.reviews.allSatisfy({ (0..<10_000).contains($0.key)
                  && (0...1_000).contains($0.value.streak)
                  && $0.value.reviewedAt.timeIntervalSinceReferenceDate.isFinite
                  && $0.value.due.timeIntervalSinceReferenceDate.isFinite
                  && $0.value.due >= $0.value.reviewedAt }),
              progress.certifications.keys.allSatisfy({ !$0.isEmpty && $0.utf8.count <= 96
                  && $0.rangeOfCharacter(from: .controlCharacters) == nil })
        else { throw AcademyWebImport.Rejection.malformed }
    }
}
