import Foundation

/// A QR is only a local prefill candidate. This helper never connects or stores credentials.
enum NativeInvitationCandidate {
    static func accepted(_ raw: String?) -> String? {
        guard let raw, raw.utf8.count <= 4_096, (try? DeviceInvitation(raw)) != nil else { return nil }
        return raw
    }
}
