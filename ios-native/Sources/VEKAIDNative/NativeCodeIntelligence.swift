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
        let structure: [String]
        let syntaxNotes: [String]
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
        // Do not infer the meaning of arbitrary programs or execute code. A narrow
        // signal for assignment in conditions deliberately excludes quotes/comments.
        var structure: [String] = []
        var syntaxNotes: [String] = []
        if detected == .python {
            let codeLines = pieces.map(String.init).filter {
                !$0.trimmingCharacters(in: .whitespaces).hasPrefix("#")
            }
            func add(_ pattern: String, _ fr: String, _ en: String) {
                if codeLines.contains(where: { $0.range(of: pattern, options: .regularExpression) != nil }) {
                    structure.append(NativeCodeRuleBook.text(fr, en, locale: locale))
                }
            }
            add(#"^\s*class\s+\w+"#, "Structure une classe pour regrouper des méthodes et des données.", "Defines a class to group methods and data.")
            add(#"^\s*def\s+\w+"#, "Déclare une fonction : examine ses paramètres comme entrées.", "Defines a function: examine its parameters as inputs.")
            add(#"^\s*(?:for|while)\b"#, "Répète des opérations ; cherche ce qui évolue à chaque itération.", "Repeats operations; look for what changes each iteration.")
            add(#"^\s*(?:if|elif|else)\b"#, "Choisit des branches selon des conditions.", "Chooses branches according to conditions.")
            add(#"^\s*break\b"#, "Peut arrêter la boucle avant la fin.", "May exit the loop early.")
            add(#"^\s*return\b"#, "Renvoie un résultat ; vérifie les cas limites et le type attendu.", "Returns a result; check edge cases and the expected type.")
            for (index, piece) in pieces.enumerated() {
                let raw = String(piece)
                guard !raw.contains("\""), !raw.contains("'"), !raw.contains("#") else { continue }
                if raw.range(of: #"^\s*(?:if|elif|while)\s+[A-Za-z_]\w*\s*=(?!=)[^:\n]*:"#,
                             options: .regularExpression) != nil {
                    syntaxNotes.append("\(index + 1): " + NativeCodeRuleBook.text(
                        "Vérifie le signe = dans cette condition : une comparaison utilise généralement ==. Une erreur de copie est possible.",
                        "Check the = in this condition: a comparison usually uses ==. A copying error is possible.", locale: locale))
                }
            }
        }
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
                        structure: structure, syntaxNotes: syntaxNotes,
                        containsPotentialSecret: redactor?.matches(normalized) == true)
    }

    struct GlossaryEntry: Identifiable {
        let term: String
        let definition: String
        var id: String { term }
    }

    private static let glossary: [(String, String, String)] = [
            ("PWA", "PWA : application web installable, pouvant disposer de fonctions hors ligne.", "PWA: an installable web app that can offer offline features."),
            ("OAuth", "OAuth : délégation d’autorisation sans partager son mot de passe avec l’application cliente.", "OAuth: delegated authorization without sharing your password with the client app."),
            ("IAM", "IAM : gestion des identités et des droits d’accès.", "IAM: identity and access management."),
            ("SaaS", "SaaS : logiciel fourni comme service via un réseau.", "SaaS: software delivered as a service over a network."),
            ("API", "API : interface définissant comment des logiciels échangent des données ou des actions.", "API: an interface defining how software exchanges data or actions."),
            ("TLS", "TLS : protocole protégeant les échanges réseau en transit.", "TLS: a protocol that protects network traffic in transit."),
            ("CI", "CI : intégration continue, vérifications automatisées à chaque changement.", "CI: continuous integration, automated checks on changes."),
            ("MFA", "MFA : authentification avec plusieurs facteurs distincts.", "MFA: authentication using multiple distinct factors."),
            ("DNS", "DNS : système de résolution des noms de domaine en enregistrements, notamment en adresses IP.", "DNS: resolves domain names to records, including IP addresses."),
            ("DHCP", "DHCP : attribue les paramètres réseau, comme une adresse IP, à un client.", "DHCP: assigns network settings such as an IP address to a client."),
            ("TCP", "TCP : protocole de transport fiable avec connexion et remise ordonnée des données.", "TCP: connection-oriented transport with reliable, ordered delivery."),
            ("UDP", "UDP : transport sans connexion qui ne garantit pas la livraison ni l’ordre.", "UDP: connectionless transport without delivery or ordering guarantees."),
            ("VPN", "VPN : tunnel réseau logique permettant de relier des appareils ou des réseaux.", "VPN: a logical network tunnel connecting devices or networks."),
            ("SQL", "SQL : langage pour interroger et manipuler les données relationnelles.", "SQL: a language for querying and manipulating relational data."),
            ("OCR", "OCR : reconnaissance optique de caractères dans des images.", "OCR: optical character recognition in images."),
            ("LLM", "LLM : modèle de langage entraîné à traiter et générer du texte.", "LLM: a language model trained to process and generate text."),
            ("RAG", "RAG : génération de réponses enrichie par des documents récupérés.", "RAG: generation augmented with retrieved documents."),
            ("SRS", "SRS : révision espacée selon des intervalles planifiés.", "SRS: spaced repetition using scheduled intervals."),
            ("MDM", "MDM : gestion centralisée des appareils mobiles et de leurs politiques.", "MDM: centralized management of mobile devices and their policies.")
        ]

    static func learningGlossaryEntries(_ source: String? = nil, locale: String) -> [GlossaryEntry] {
        glossary.compactMap { term in
            if let source, source.range(of: "\\b" + NSRegularExpression.escapedPattern(for: term.0) + "\\b",
                                       options: [.regularExpression, .caseInsensitive]) == nil { return nil }
            return GlossaryEntry(term: term.0, definition: NativeCodeRuleBook.text(term.1, term.2, locale: locale))
        }
    }

    static func learningGlossary(_ source: String, locale: String) -> String? {
        let found = learningGlossaryEntries(source, locale: locale)
        return found.isEmpty ? nil : found.map(\.definition).joined(separator: "\n\n")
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
