import Foundation

/// Historical *web* evidence, unrelated to the current iPhone or Windows connection.
enum NativeSecurityEvidence {
    // Baseline security-center.js on web main 4ed08898; verified against scan job output.
    static let date = "2026-11-28"
    static let run = "46116826789"
    static let urls = 23
    static let passedRules = 58
    static let warnings = 10
    static let failedRules = 0
    // GitHub marked the run failed with exit code 2; 0 FAIL rules is not a green run.
    static let workflowSucceeded = false
    static let workflowExitCode = 2

    enum ReviewItem: String, CaseIterable {
        case csp = "CSP"
        case antiClickjacking = "Anti-clickjacking"
        case contentTypeOptions = "X-Content-Type-Options"
        case permissionsPolicy = "Permissions-Policy"
        case cache = "Cache"
        case privateIPDisclosure = "Private IP disclosure"
    }

    enum EvidenceLink: String, CaseIterable {
        case reference, history, remediation

        var path: String {
            switch self {
            case .reference: return "/actions/runs/" + NativeSecurityEvidence.run
            case .history: return "/actions"
            case .remediation: return "/pull/103"
            }
        }

        // All destinations are fixed public evidence, never imported from a report or QR code.
        var url: URL? { URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app" + path) }
    }
}
