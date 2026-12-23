import SwiftUI

/// The four Studio kinds. In the commercial app each one is the user's own projects of that kind
/// (missions created from the card), stored with the rest of the user's missions in their space.
/// Nothing here reads the owner's catalogue, a network service or another user's data.
enum NativeStudioKind: String, CaseIterable, Identifiable, Sendable {
    case image, video, shortform, voice
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .image: "photo"
        case .video: "film"
        case .shortform: "rectangle.stack"
        case .voice: "waveform"
        }
    }

    /// Same names as the original cards; the voice name is localized.
    func name(_ language: NativeShellLocale) -> String {
        switch self {
        case .image: "Image Studio"
        case .video: "AI Video Factory"
        case .shortform: "Shortform Studio"
        case .voice: NativeReleaseCopy.text(.voiceName, language: language)
        }
    }

    func detail(_ language: NativeShellLocale) -> String {
        switch self {
        case .image: NativeReleaseCopy.text(.imageDetail, language: language)
        case .video: NativeReleaseCopy.text(.videoDetail, language: language)
        case .shortform: NativeReleaseCopy.text(.shortformDetail, language: language)
        case .voice: NativeReleaseCopy.text(.voiceDetail, language: language)
        }
    }

    /// The user's missions of this kind, in their stored order.
    func missions(in all: [Mission]) -> [Mission] {
        all.filter { $0.studio == rawValue }
    }
}

/// Access to the user's missions, owned by RootView: the single reader and writer of the store,
/// so a Studio addition can never be overwritten by a stale copy.
struct NativeStudioMissions {
    let missions: [Mission]
    let available: Bool
    let add: (Mission) -> Bool
}

/// One Studio kind for the user: their projects of this kind and a way to start a new one.
struct NativeClientStudioView: View {
    let kind: NativeStudioKind
    let language: NativeShellLocale
    let store: NativeStudioMissions
    @State private var draftID = UUID()

    var body: some View {
        let mine = kind.missions(in: store.missions)
        VEKAIDSignatureList(editorial: true) {
            Section {
                NativeEditorialPhoto(asset: "ApprovedMetal", height: 148)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: kind.icon).font(.largeTitle.weight(.light))
                        .accessibilityHidden(true)
                    Text(kind.name(language)).font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text(kind.detail(language)).foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
                NavigationLink {
                    NativeMissionEditor(mission: Mission(id: draftID, title: "", studio: kind.rawValue),
                                        language: language, creating: true) { draft in
                        var tagged = draft
                        tagged.studio = kind.rawValue
                        guard store.add(tagged) else { return false }
                        draftID = UUID()
                        return true
                    }
                } label: {
                    Label(language.text(.newMission), systemImage: "square.and.pencil")
                        .font(.headline)
                }
                .disabled(!store.available || store.missions.count >= NativeMissionChanges.maxCount)
                .accessibilityIdentifier("native-studio-new-\(kind.rawValue)")
                if store.missions.count >= NativeMissionChanges.maxCount {
                    Text(language.text(.missionLimit)).foregroundStyle(.secondary)
                }
            }
            Section(language.text(.missions)) {
                if mine.isEmpty {
                    Text(language.text(.noMissions))
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("native-studio-empty-\(kind.rawValue)")
                }
                ForEach(mine) { mission in
                    VStack(alignment: .leading, spacing: 4) {
                        Label(mission.title, systemImage: mission.completed ? "checkmark.circle.fill" : "circle")
                        if let preview = mission.workPreview {
                            Text(preview).font(.footnote).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native-studio-mission")
                }
            }
        }
        .navigationTitle(kind.name(language))
    }
}

