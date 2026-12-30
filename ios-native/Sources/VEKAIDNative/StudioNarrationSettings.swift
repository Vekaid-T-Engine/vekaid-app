import Foundation

struct StudioNarrationSettings: Codable, Equatable {
    static let key = "vekaid.native.studio.narrationSettings.v1"
    let locale: String
    let voice: String
    let pitch: Double
    let rate: Double

    static func restore(_ bytes: Data) -> Self? {
        guard bytes.count <= 4096,
              let settings = try? JSONDecoder().decode(Self.self, from: bytes),
              settings.locale.utf8.count <= 128, settings.voice.utf8.count <= 1024,
              (0.8...1.2).contains(settings.pitch),
              (0.35...0.6).contains(settings.rate) else { return nil }
        return settings
    }
}
