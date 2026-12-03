import SwiftUI
import Foundation

public struct RootView: View {
    private enum SectionID: String {
        case home, work, academy, intelligence, you
    }
    @AppStorage("vekaid.native.missions.v1") private var stored = Data()
    @AppStorage("vekaid.native.reduceMotion.v1") private var appReduceMotion = false
    @State private var missions: [Mission] = []
    @State private var title = ""
    @State private var missionFilter: NativeMissionFilter = .all
    @State private var missionSearch = ""
    @State private var failed = false
    @State private var loaded = false
    @State private var selection: SectionID = .home
    @Environment(\.locale) private var systemLocale
    @AppStorage(NativeShellLocale.preferenceKey) private var preferredLanguage = ""
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @State private var showIdent = true

    public init() {}

    private var language: NativeShellLocale {
        .resolve(preferredLanguage, systemIdentifier: systemLocale.identifier)
    }

    private var reduceMotion: Bool { systemReduceMotion || appReduceMotion }
    private var openMissions: Int { missions.filter { !$0.completed }.count }

    public var body: some View {
        TabView(selection: $selection) {
            NavigationStack { home }.tabItem { Label(language.text(.home), systemImage: "house") }.tag(SectionID.home)
            NavigationStack { work }.tabItem { Label(language.text(.work), systemImage: "briefcase") }.tag(SectionID.work)
            NavigationStack { AcademyView() }
                .tabItem { Label(language.text(.academy), systemImage: "graduationcap") }.tag(SectionID.academy)
            NavigationStack { NativeLiveView() }
                .tabItem { Label(language.text(.intel), systemImage: "antenna.radiowaves.left.and.right") }.tag(SectionID.intelligence)
            NavigationStack { settings }.tabItem { Label(language.text(.you), systemImage: "person.crop.circle") }.tag(SectionID.you)
        }
        .nativeShellLocale(language)
        .tint(VEKAIDTheme.ink)
        .environment(\.vekaidReduceMotion, appReduceMotion)
        .preferredColorScheme(.dark)
        .overlay {
            if showIdent && !reduceMotion {
                LaunchIdent().transition(.opacity).allowsHitTesting(false)
            }
        }
        .task(id: reduceMotion) {
            guard showIdent else { return }
            if !reduceMotion { try? await Task.sleep(nanoseconds: 740_000_000) } // Ident duration only; no data load waits on it.
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { showIdent = false }
        }
        .task {
            guard !loaded else { return }
            defer { loaded = true }
            guard !stored.isEmpty else { return }
            do { missions = try JSONDecoder().decode([Mission].self, from: stored) }
            catch { failed = true }
        }
    }

    private var home: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VEKAIDTheme.sectionGap) {
                VEKAIDPanel {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .center, spacing: 12) {
                            missionHeadline
                            Spacer(minLength: 0)
                            VEKAIDOrbit().frame(width: 106, height: 106)
                        }
                        VStack(alignment: .leading, spacing: 12) {
                            missionHeadline
                            VEKAIDOrbit().frame(width: 100, height: 100)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text(language.text(.quickAccess)).font(.headline).accessibilityAddTraits(.isHeader)
                    destination(language.text(.openWork), icon: "briefcase", tab: .work)
                    destination(language.text(.openAcademy), icon: "graduationcap", tab: .academy)
                    destination(language.text(.openIntel), icon: "antenna.radiowaves.left.and.right", tab: .intelligence)
                    NavigationLink {
                        NativeBriefingView()
                    } label: {
                        Label(language.text(.readBriefing), systemImage: "newspaper")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                    NavigationLink {
                        GuardianAuditsView()
                    } label: {
                        Label("VEKAID Guardian", systemImage: "checkmark.shield")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                    NavigationLink {
                        NativeEcosystemView()
                    } label: {
                        Label("Projets et agents", systemImage: "square.grid.2x2")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                    NavigationLink {
                        NativeGitHubSnapshotView()
                    } label: {
                        Label("GitHub", systemImage: "point.3.connected.trianglepath.dotted")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                    NavigationLink {
                        NativeWorkspaceView()
                    } label: {
                        Label(language.text(.openWorkspace), systemImage: "tray.full")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }.buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
                }
            }
            .padding(VEKAIDTheme.pageInset)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)

        }
        .background { VEKAIDAtmosphere() }
        .navigationTitle(language.text(.today)).navigationBarTitleDisplayMode(.inline)
    }

    private var missionHeadline: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("VEKAID").font(.caption.weight(.semibold)).tracking(5).accessibilityHidden(true)
            Text(language.text(.missionControl)).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            if failed {
                Text(language.text(.storageUnavailable))
            } else if loaded {
                Text(language.activeMissionCount(openMissions)).monospacedDigit()
            } else {
                ProgressView().accessibilityLabel(Text(language.text(.loadingMissions)))
            }
        }
        .foregroundStyle(VEKAIDTheme.ink)
    }

    private func destination(_ label: String, icon: String, tab: SectionID) -> some View {
        Button {
            selection = tab
        } label: {
            Label(label, systemImage: icon)
                .frame(maxWidth: .infinity, alignment: .leading)
        }.buttonStyle(VEKAIDActionStyle(emphasis: .secondary))
    }

    private var work: some View {
        List {
            Section(language.text(.newMission)) {
                TextField(language.text(.missionTitle), text: $title)
                Button(language.text(.addMission)) {
                    guard let value = NativeMissionChanges.title(title),
                          missions.count < NativeMissionChanges.maxCount else { return }
                    if save(missions + [Mission(title: value)]) { title = "" }
                }.disabled(!loaded || failed || NativeMissionChanges.title(title) == nil
                           || missions.count >= NativeMissionChanges.maxCount)
                if missions.count >= NativeMissionChanges.maxCount {
                    Text(language.text(.missionLimit))
                        .foregroundStyle(.secondary)
                } else if title.utf16.count > NativeMissionChanges.maxTitle {
                    Text(language.text(.missionTitleLimit))
                        .foregroundStyle(.secondary)
                }
            }
            Section(language.text(.missions)) {
                Picker(language.text(.missionFilter), selection: $missionFilter) {
                    Text(language.text(.allMissions)).tag(NativeMissionFilter.all)
                    Text(language.text(.activeStatus)).tag(NativeMissionFilter.active)
                    Text(language.text(.completedStatus)).tag(NativeMissionFilter.done)
                }
                let results = missionFilter.apply(missions, query: missionSearch)
                if loaded && !failed && results.isEmpty {
                    Text(missions.isEmpty ? language.text(.noMissions) : language.text(.noMissionMatches))
                        .foregroundStyle(.secondary)
                }
                ForEach(results) { mission in
                    NavigationLink {
                        NativeMissionEditor(mission: mission) { updated in
                            guard let i = missions.firstIndex(where: { $0.id == updated.id }),
                                  missions[i] == mission else { return false }
                            var next = missions
                            next[i] = updated
                            return save(next)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(verbatim: mission.title).font(.headline)
                            Text(mission.completed ? language.text(.completedStatus) : language.text(.activeStatus)).font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }.disabled(failed)
                }
                if failed { Text(language.text(.storageProtected)).foregroundStyle(.secondary) }
            }
        }
        .searchable(text: $missionSearch, prompt: Text(language.text(.searchMission)))
        .navigationTitle(language.text(.work))
    }

    private var settings: some View {
        List {
            NativeLanguageSettings(selection: $preferredLanguage, language: language)
            Section(language.text(.accessibility)) {
                Toggle(language.text(.reduceMotion), isOn: $appReduceMotion)
                if systemReduceMotion {
                    Text(language.text(.systemReduceMotion))
                        .foregroundStyle(.secondary)
                }
            }
            Section(language.text(.data)) {
                NavigationLink {
                    NativeWorkspaceView()
                } label: {
                    Label(language.text(.workspaceMigration), systemImage: "tray.full")
                }
                Text(language.text(.separateStorage))
                    .foregroundStyle(.secondary)
            }
        }.navigationTitle(language.text(.you))
    }

    private func save(_ proposal: [Mission]) -> Bool {
        guard loaded, !failed else { return false }
        do {
            let bytes = try JSONEncoder().encode(proposal)
            guard bytes.count <= 5_000_000 else { return false }
            stored = bytes
            missions = proposal
            return true
        } catch { failed = true; return false }
    }
}
