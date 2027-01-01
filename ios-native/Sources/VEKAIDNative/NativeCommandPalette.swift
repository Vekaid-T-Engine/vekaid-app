import SwiftUI

struct NativeCommandPalette: View {
    let language: NativeShellLocale
    let open: (NativeCommand) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.vekaidIncreasedContrast) private var appContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var query = ""
    @State private var scope: SearchScope = .all
    @Namespace private var glassNamespace
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.vekaidReduceMotion) private var appReduceMotion
    @FocusState private var focused: Bool
    @AppStorage(NativeInternalSpace.preferenceKey) private var internalSpace = false

    var body: some View {
        let copy = NativeCommandCopy(language)
        let results = NativeCommand.results(query, language: language)
            .filter { scope.includes($0) && NativeInternalSpace.isVisible($0, internalSpace: internalSpace) }
        NavigationStack {
            List {
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(VEKAIDTheme.accessibleAccent)
                        .accessibilityHidden(true)
                    TextField(copy.title, text: $query)
                        .focused($focused)
                        .submitLabel(.go)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onSubmit { if let first = results.first { open(first) } }
                        .accessibilityIdentifier("native-command-query")
                    if !query.isEmpty {
                        Button { query = ""; focused = true } label: {
                            Image(systemName: "xmark.circle.fill").font(.title3)
                                .frame(width: 44, height: 44)
                        }.buttonStyle(.plain)
                        .accessibilityLabel(NativeReleaseQualityCopy.text(.clearFilters, language.identifier))
                    }
                }
                .frame(minHeight: 48)
                .listRowBackground(rowBackground)
                Menu {
                    ForEach(SearchScope.allCases, id: \.self) { item in
                        Button {
                            scope = item
                        } label: {
                            if scope == item {
                                Label(item.title(language), systemImage: "checkmark")
                            } else {
                                Text(item.title(language))
                            }
                        }
                    }
                } label: {
                    Label(scope.title(language), systemImage: "line.3.horizontal.decrease.circle")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .accessibilityIdentifier("native-command-scope")
                .listRowBackground(rowBackground)
                ScrollView(.horizontal, showsIndicators: false) {
                    VEKAIDGlassGroup {
                    HStack(spacing: 8) {
                        ForEach(SearchScope.allCases, id: \.self) { item in
                            Button {
                                withAnimation(systemReduceMotion || appReduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.85)) { scope = item }
                            } label: {
                                NativeUXChip(title: item.title(language), selected: scope == item, glassNamespace: glassNamespace)
                            }.buttonStyle(NativeEditorialPressStyle())
                        }
                    }
                    }
                    .padding(.vertical, 7)
                }
                .listRowBackground(rowBackground)
                .accessibilityIdentifier("native-command-scope-chips")
                if results.isEmpty {
                    Text(copy.empty).foregroundStyle(.secondary)
                        .listRowBackground(rowBackground)
                }
                ForEach(results) { command in
                    Button { open(command) } label: {
                        HStack(spacing: 12) {
                            Image(systemName: command.symbol)
                                .foregroundStyle(VEKAIDTheme.accessibleAccent)
                                .frame(width: 34, height: 34)
                                .background(VEKAIDTheme.surfaceRaised, in: RoundedRectangle(cornerRadius: 10))
                                .accessibilityHidden(true)
                            Text(command.title(language))
                                .foregroundStyle(VEKAIDTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 4)
                            Image(systemName: "arrow.up.forward")
                                .font(.caption.weight(.semibold))
                                .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(NativeEditorialPressStyle())
                    .accessibilityIdentifier("native-command-" + command.rawValue)
                    .listRowBackground(rowBackground)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background {
                if #unavailable(iOS 16.4) {
                    VEKAIDTheme.floating.ignoresSafeArea()
                }
            }
            .navigationTitle(copy.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(copy.close) { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
            }
            .onAppear { focused = true }
        }
        .nativeShellLocale(language)
        .modifier(CommandPalettePresentation(opaque: reduceTransparency || systemContrast == .increased || appContrast))
    }

    private enum SearchScope: CaseIterable, Hashable {
        case all, work, academy, intelligence, you

        func includes(_ command: NativeCommand) -> Bool {
            switch self {
            case .all: return true
            case .work: return [NativeCommand.missions, .workspace, .secondBrain, .projects, .agents, .studio, .playbook].contains(command)
            case .academy: return [NativeCommand.academy, .certifications, .evidence].contains(command)
            case .intelligence: return [NativeCommand.briefing, .live, .security, .guardian, .ecosystem, .github, .release].contains(command)
            case .you: return [NativeCommand.profile, .today].contains(command)
            }
        }

        func title(_ language: NativeShellLocale) -> String {
            switch self {
            case .all:
                return ["fr": "Toutes les destinations", "en": "All destinations", "ar": "كل الوجهات",
                        "de": "Alle Ziele", "es": "Todos los destinos", "hi": "सभी गंतव्य",
                        "id": "Semua tujuan", "it": "Tutte le destinazioni", "ja": "すべての画面",
                        "ko": "모든 화면", "nl": "Alle bestemmingen", "pt": "Todos os destinos",
                        "ru": "Все разделы", "tr": "Tüm hedefler", "vi": "Tất cả điểm đến",
                        "zh-Hans": "所有页面"][language.identifier] ?? "All destinations"
            case .work: return language.text(.work)
            case .academy: return language.text(.academy)
            case .intelligence: return language.text(.intel)
            case .you: return language.text(.you)
            }
        }
    }

    private var rowBackground: Color {
        // Rows sit on the floating window: a faint lift of it, never a new colour.
        (reduceTransparency || systemContrast == .increased || appContrast)
            ? VEKAIDTheme.Elevation.primary.color : Color.white.opacity(0.05)
    }
}

private struct CommandPalettePresentation: ViewModifier {
    let opaque: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if VEKAIDSystemGlass.available && !opaque {
            content // system presentation material and scroll-edge behaviour
        } else if #available(iOS 16.4, *) {
            content.presentationBackground {
                // Global search is a floating window: the top elevation, over the system material.
                if opaque {
                    VEKAIDTheme.floating
                } else {
                    Rectangle()
                        .fill(.regularMaterial)
                        .overlay(VEKAIDTheme.floating.opacity(0.72))
                }
            }
        } else {
            content
        }
    }
}
