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

    func workflow(_ language: NativeShellLocale) -> [String] {
        let fr = language.identifier == "fr"
        switch self {
        case .image: return fr ? ["Décris l’image, son public, son format et ses contraintes.", "Crée l’image avec ton outil autorisé (ex. GIMP ou Krita).", "Note le chemin du fichier, vérifie les droits et conserve la preuve."] : ["Describe the image, audience, format and constraints.", "Create the image in your authorized tool (e.g. GIMP or Krita).", "Record its file path, check rights and keep evidence."]
        case .video: return fr ? ["Écris un scénario court et découpe-le en plans.", "Filme ou crée tes plans puis monte-les avec un outil externe, par exemple Blender ou Shotcut.", "Vérifie son, sous-titres, droits et export final."] : ["Write a short script and split it into shots.", "Film or create shots, then edit in an external tool such as Blender or Shotcut.", "Check sound, captions, rights and final export."]
        case .shortform: return fr ? ["Définis le sujet, l’accroche et une durée cible.", "Prépare le montage vertical, les sous-titres et l’appel à l’action.", "Vérifie la lisibilité et le rendu sur téléphone avant publication."] : ["Choose a topic, hook and target duration.", "Prepare vertical editing, captions and call to action.", "Check readability and phone playback before publishing."]
        case .voice: return fr ? ["Écris le texte et précise le ton, la langue et la durée.", "Enregistre une voix autorisée dans un outil externe, par exemple Audacity.", "Nettoie et écoute le fichier final; conserve les autorisations."] : ["Write the script and specify tone, language and duration.", "Record an authorized voice in an external tool such as Audacity.", "Clean and listen to the result; retain permissions."]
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
                DisclosureGroup(language.identifier == "fr" ? "Comment utiliser ce Studio" : "How to use this Studio") {
                    Text(language.identifier == "fr" ? "VEKAID prépare et organise tes projets. Il ne génère ni image, ni vidéo, ni voix directement dans cette version." : "VEKAID plans and organizes your projects. This version does not directly generate images, video or voice.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    ForEach(Array(kind.workflow(language).enumerated()), id: \.offset) { step in
                        Text("\(step.offset + 1). \(step.element)").font(.subheadline)
                    }
                    Text(language.identifier == "fr" ? "Touche Nouvelle mission, enregistre ton objectif puis retrouve ton projet ici." : "Tap New mission, save your goal and find your project here.").font(.footnote)
                }
                .accessibilityIdentifier("native-studio-guide-\(kind.rawValue)")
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

