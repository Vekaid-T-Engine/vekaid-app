import SwiftUI
import UIKit

@MainActor
struct NativeCodeIntelligenceView: View {
    let language: NativeShellLocale
    @State private var input = ""
    @State private var selection: NativeCodeIntelligence.Language = .auto
    @State private var result: NativeCodeIntelligence.Analysis?
    @State private var notice: String?
    @State private var confirmCopy = false
    @State private var analysisRevision = 0
    @FocusState private var editingCode: Bool

    private func tr(_ fr: String, _ en: String) -> String {
        NativeCodeRuleBook.text(fr, en, locale: language.identifier)
    }

    private var codeLabel: String { tr("Code à comprendre", "Code to understand") }

    var body: some View {
        ScrollViewReader { reader in
        VEKAIDSignatureList {
            Section {
                Text(codeLabel).font(.headline).accessibilityAddTraits(.isHeader)
                Text(tr("Analyse locale par règles, sans IA ni exécution. Les résultats sont partiels et ne prouvent pas que le code est sûr.",
                        "Local rule-based analysis, no AI or execution. Results are partial and do not prove code is safe."))
                    .foregroundStyle(.secondary)
                Text(tr("Colle le texte d’un exercice ou d’une capture. Vérifie les caractères copiés (indentation, =, ==), sélectionne le langage si nécessaire, puis analyse. Ton code reste local.", "Paste text from an exercise or screenshot. Check copied characters (indentation, =, ==), select the language if needed, then analyze. Your code stays local."))
                    .font(.subheadline).foregroundStyle(.secondary)
                if input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button(tr("Essayer un exemple", "Try an example")) {
                        input = "for number in range(3):\n    print(number)"
                        selection = .auto
                        editingCode = false
                    }
                    .accessibilityIdentifier("native-code-example")
                }
                TextEditor(text: $input)
                    .focused($editingCode)
                    .font(.body.monospaced())
                    .environment(\.layoutDirection, .leftToRight)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .frame(minHeight: 128)
                    .accessibilityLabel(codeLabel)
                    .accessibilityIdentifier("native-code-input")
                    .onChange(of: input) { _ in
                        if input.utf16.count > NativeCodeIntelligence.maxUnits {
                            input = String(decoding: input.utf16.prefix(NativeCodeIntelligence.maxUnits), as: UTF16.self)
                        }
                        result = nil
                        notice = nil
                    }
                if editingCode {
                    Button {
                        editingCode = false
                    } label: {
                        Label(tr("Masquer le clavier", "Hide keyboard"), systemImage: "keyboard.chevron.compact.down")
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .accessibilityIdentifier("native-code-dismiss-keyboard-inline")
                }
                Picker(tr("Langage", "Language"), selection: $selection) {
                    ForEach(NativeCodeIntelligence.Language.allCases) { item in
                        Text(item == .auto ? tr("Automatique", "Automatic") : item.rawValue).tag(item)
                    }
                }
                .onChange(of: selection) { _ in result = nil; notice = nil }
                Button {
                    editingCode = false
                    analyze()
                } label: {
                    Label(tr("Analyser le code", "Analyze code"), systemImage: "chevron.left.forwardslash.chevron.right")
                        .frame(maxWidth: .infinity)
                }
                    .vekaidSystemAction(emphasis: .primary)
                    .accessibilityIdentifier("native-code-analyze")
                if let notice { Text(notice).accessibilityAddTraits(.updatesFrequently) }
            }
            if let result {
                Section {
                    Text(tr("Explication ligne par ligne", "Line-by-line explanation"))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("native-code-results")
                        .id("native-code-results")
                    ForEach(result.lines) { line in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(verbatim: "\(line.id) · \(line.text)")
                                .font(.body.monospaced())
                                .environment(\.layoutDirection, .leftToRight)
                            Text(line.explanation).font(.subheadline)
                                .accessibilityIdentifier("native-code-result-line-\(line.id)")
                        }
                    }
                }
                Section {
                    Text(tr("Ces indices montrent la structure possible du programme, pas son objectif garanti ni sa validité. Pour comprendre un algorithme, compare ses entrées, ses étapes et son résultat attendu.",
                            "These clues show the possible program structure, not its guaranteed purpose or validity. To understand an algorithm, compare its inputs, steps and expected result."))
                    if result.structure.isEmpty {
                        Text(tr("La structure ne peut pas être déduite avec les règles actuelles.", "Structure cannot be inferred with the current rules.")).foregroundStyle(.secondary)
                    }
                    ForEach(result.structure, id: \.self) { Text($0) }
                    ForEach(result.syntaxNotes, id: \.self) {
                        Label($0, systemImage: "exclamationmark.triangle")
                    }
                    Text(tr("Vérifie les lignes inconnues ou incomplètes ; les règles ne remplacent pas un analyseur syntaxique.", "Check unknown or incomplete lines; the rules do not replace a parser.")).font(.footnote).foregroundStyle(.secondary)
                } header: {
                    Text(tr("Comprendre le programme", "Understand the program"))
                }
                Section {
                    Text(tr("Langage : ", "Language: ") + (result.language?.rawValue
                          ?? tr("Indéterminé ou mixte", "Unknown or mixed")))
                    Text(result.recognized.formatted(.number.locale(language.locale)) + "/"
                         + result.lines.count.formatted(.number.locale(language.locale))
                         + tr(" lignes reconnues par les règles.", " lines recognized by rules."))
                    if !result.lines.isEmpty {
                        ProgressView(value: Double(result.recognized), total: Double(result.lines.count))
                            .tint(VEKAIDTheme.progress)
                            .accessibilityHidden(true)
                    }
                    if result.warnings.isEmpty {
                        Text(tr("Aucun motif connu repéré ; cela ne garantit pas la sécurité.",
                                "No known pattern found; this does not guarantee safety."))
                    } else {
                        ForEach(result.warnings.indices, id: \.self) { Text(result.warnings[$0]) }
                    }
                    Button(tr("Copier une demande pour ChatGPT", "Copy request for ChatGPT")) { confirmCopy = true }
                        .disabled(result.containsPotentialSecret)
                } header: {
                    Text(tr("Points de vigilance", "Risk indicators"))
                }

            }
        }
        .onChange(of: analysisRevision) { _ in
            reader.scrollTo("native-code-results", anchor: .top)
        }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Code Intelligence")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    editingCode = false
                } label: {
                    Label(tr("Terminé", "Done"), systemImage: "keyboard.chevron.compact.down")
                }
                .accessibilityIdentifier("native-code-dismiss-keyboard")
            }
        }
        .confirmationDialog(tr("Copier une demande pour ChatGPT", "Copy request for ChatGPT"),
                            isPresented: $confirmCopy, titleVisibility: .visible) {
            Button(tr("Copier une demande pour ChatGPT", "Copy request for ChatGPT")) { copyPrompt() }
        }
    }

    private func analyze() {
        do {
            result = try NativeCodeIntelligence.analysis(input, selection: selection, locale: language.identifier)
            notice = nil
            analysisRevision += 1
        } catch NativeCodeIntelligence.Rejection.empty {
            notice = tr("Colle un extrait de code.", "Paste a code snippet.")
        } catch {
            notice = tr("Extrait trop long. Limite : 600 lignes et 20 000 caractères.", "Snippet too long. Limit: 600 lines and 20,000 characters.")
        }
    }

    private func copyPrompt() {
        guard result?.containsPotentialSecret == false else { return }
        let prompt = tr("Explique ce code pour un débutant, ligne par ligne, avec glossaire, risques et exercice. Ne l’exécute pas.",
                        "Explain this code for a beginner, line by line, with glossary, risks and exercise. Do not execute it.")
        UIPasteboard.general.setItems([["public.utf8-plain-text": prompt + "\n\n" + input]],
                                      options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
        notice = tr("Demande copiée. Vérifie les secrets avant de la partager.",
                    "Request copied. Check for secrets before sharing.")
    }
}
