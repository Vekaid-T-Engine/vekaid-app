import Foundation

/// Local syntax hints only. It never evaluates, executes, logs, saves, or transmits input.
enum NativeCodeIntelligence {
    enum Language: String, CaseIterable, Identifiable, Sendable {
        case auto, python = "Python", javascript = "JavaScript", powerShell = "PowerShell"
        case bash = "Bash", sql = "SQL", html = "HTML"
        var id: String { rawValue }
    }

    enum Rejection: Error, Equatable { case empty, tooLarge }

    struct Line: Identifiable, Equatable, Sendable {
        let id: Int
        let text: String
        let recognized: Bool
        let explanation: String
    }

    struct Analysis: Equatable, Sendable {
        let language: Language?
        let lines: [Line]
        let warnings: [String]
        let containsPotentialSecret: Bool
        var recognized: Int { lines.filter(\.recognized).count }
    }

    private struct Rule {
        let expression: NSRegularExpression
        let fr, en: String
        func matches(_ text: String) -> Bool {
            expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        }
        func explanation(locale: String) -> String { NativeCodeRuleBook.text(fr, en, locale: locale) }
    }

    static let maxUnits = 20_000
    static let maxLines = 600
    private static let rules = compile(NativeCodeRuleBook.rules)
    private static let pythonRules = compile(NativeCodeRuleBook.pythonRules)
    private static let risks = compile(NativeCodeRuleBook.risks)
    private static let candidates: [(Language, String)] = [
        (.python, #"(?m)^\s*(?:def\s+\w+\(|from\s+\S+\s+import\s+|import\s+\w+)|\bprint\s*\("#),
        (.javascript, #"\b(?:const|let|function)\s+\w+|console\.log|=>"#),
        (.powerShell, #"(?i)\b(?:Get-Item|Get-ChildItem|Write-Host|Invoke-WebRequest|Remove-Item)\b|\$\w+\s*="#),
        (.bash, #"(?m)^#!.*(?:bash|/sh)|^\s*(?:echo\s|fi\s*$|sudo\s)"#),
        (.sql, #"(?i)\bSELECT\b[\s\S]*\bFROM\b|\bCREATE\s+TABLE\b"#),
        (.html, #"(?i)<(?:html|div|body|p|script)\b"#)
    ]

    static func analysis(_ input: String, selection: Language, locale: String) throws -> Analysis {
        guard input.utf16.count <= maxUnits else { throw Rejection.tooLarge }
        guard !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw Rejection.empty }
        let normalized = input.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let pieces = normalized.split(separator: "\n", omittingEmptySubsequences: false)
        guard pieces.count <= maxLines else { throw Rejection.tooLarge }
        let candidatesFound = candidates.filter { normalized.range(of: $0.1, options: .regularExpression) != nil }
        let detected: Language? = selection == .auto ? (candidatesFound.count == 1 ? candidatesFound.first?.0 : nil) : selection
        let redactor = risks.last
        let warnings = risks.filter { $0.matches(normalized) }.map { $0.explanation(locale: locale) }
        let lines: [Line] = pieces.enumerated().compactMap { index, text in
            let raw = String(text)
            guard !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            let found = (detected == .python ? pythonRules + rules : rules).filter { $0.matches(raw) }
            let caption = found.isEmpty
                ? NativeCodeRuleBook.text("Instruction non reconnue par les règles locales.", "Instruction not recognized by local rules.", locale: locale)
                : found.map { $0.explanation(locale: locale) }.joined(separator: " ")
            let display = redactor?.matches(raw) == true ? "••••••" : raw
            return Line(id: index + 1, text: display, recognized: !found.isEmpty, explanation: caption)
        }
        return Analysis(language: detected, lines: lines, warnings: warnings,
                        containsPotentialSecret: redactor?.matches(normalized) == true)
    }

    static var validRuleCount: Int { rules.count }
    static var validPythonRuleCount: Int { pythonRules.count }
    static var validWarningCount: Int { risks.count }

    private static func compile(_ items: [NativeCodeRuleBook.Rule]) -> [Rule] {
        items.compactMap { item in
            guard let re = try? NSRegularExpression(pattern: item.expression) else { return nil }
            return Rule(expression: re, fr: item.fr, en: item.en)
        }
    }
}
