import Foundation

/// Two-phase removal of an account's personal folders. Every existing folder is moved
/// aside first; if one move fails, the folders already moved are put back so the
/// account (and its preferences) stays intact and its deletion can be retried later.
enum NativeAccountFolderStaging {
    struct Staged: Equatable {
        let original: URL
        let aside: URL
    }

    static func stage(_ directories: [URL], fileManager: FileManager = .default,
                      token: String = UUID().uuidString.lowercased()) throws -> [Staged] {
        var staged: [Staged] = []
        do {
            for directory in directories where fileManager.fileExists(atPath: directory.path) {
                let aside = directory.appendingPathExtension("deleting-" + token)
                try fileManager.moveItem(at: directory, to: aside)
                staged.append(Staged(original: directory, aside: aside))
            }
        } catch {
            rollback(staged, fileManager: fileManager)
            throw error
        }
        return staged
    }

    static func rollback(_ staged: [Staged], fileManager: FileManager = .default) {
        for item in staged.reversed() where fileManager.fileExists(atPath: item.aside.path) {
            try? fileManager.moveItem(at: item.aside, to: item.original)
        }
    }

    static func remove(_ staged: [Staged], fileManager: FileManager = .default) {
        for item in staged {
            try? fileManager.removeItem(at: item.aside)
        }
    }
}
