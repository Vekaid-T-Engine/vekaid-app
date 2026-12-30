import Foundation

struct NativeLocalProfile: Codable, Equatable {
    static let maxBytes = 4096
    static let storageKey = "vekaid.native.local-profile.v1"
    let version: Int
    let alias: String
    let focus: String

    static func make(alias: String, focus: String) throws -> Self {
        func checked(_ input: String, limit: Int) throws -> String {
            let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
            let forbidden = CharacterSet.controlCharacters.union(
                CharacterSet(charactersIn: "\u{202A}\u{202B}\u{202C}\u{202D}\u{202E}\u{2066}\u{2067}\u{2068}\u{2069}"))
            guard value.utf16.count <= limit, value.rangeOfCharacter(from: forbidden) == nil else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return value
        }
        let name = try checked(alias, limit: 64)
        let goal = try checked(focus, limit: 120)
        guard !name.isEmpty || !goal.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        return Self(version: 1, alias: name, focus: goal)
    }

    static func updatingAlias(_ input: String, in data: Data) throws -> Data {
        let prior = data.isEmpty ? nil : try decode(data)
        let goal = prior?.focus ?? ""
        if input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && goal.isEmpty {
            return Data()
        }
        let profile = try make(alias: input, focus: goal)
        if profile == prior { return data }
        return try JSONEncoder().encode(profile)
    }

    static func decode(_ source: Data) throws -> Self {
        guard !source.isEmpty && source.count <= maxBytes else { throw CocoaError(.fileReadTooLarge) }
        let value = try JSONDecoder().decode(Self.self, from: source)
        guard value.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
        return try make(alias: value.alias, focus: value.focus)
    }
}
