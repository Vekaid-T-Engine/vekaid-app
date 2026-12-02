import SwiftUI
import Foundation
struct Mission: Codable, Identifiable {
    var id = UUID()
    var title: String
    var completed = false
}
@MainActor public struct RootView: View {
    @AppStorage("vekaid.native.missions.v1") private var stored = Data()
    @State private var missions: [Mission] = []
    @State private var title = ""
    @State private var failed = false
    @State private var loaded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showIdent = true
    @StateObject private var live = NativeLiveModel()
    @Environment(\.scenePhase) private var scenePhase
    public init() {}
    public var body: some View {
        TabView {
            NavigationStack { List { Text("VEKAID Engineering Workspace"); NativeVek(); NavigationLink("Live Intelligence") { NativeLiveView(model: live) }; Text("\(missions.filter { !$0.completed }.count) missions actives") }.navigationTitle("Aujourd’hui") }.tabItem { Label("Accueil", systemImage: "house") }
            NavigationStack {
                List {
                    Section("Nouvelle mission") {
                        TextField("Titre", text: $title)
                        Button("Ajouter") {
                            let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !value.isEmpty else { return }
                            missions.append(Mission(title: value))
                            title = ""
                            save()
                        }.disabled(!loaded || failed || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    Section("Missions") {
                        ForEach($missions) { $mission in
                            Toggle(mission.title, isOn: $mission.completed)
                                .disabled(failed)
                                .onChange(of: mission.completed) { _ in save() }
                        }
                    }
                    if failed { Text("Erreur de stockage : données conservées, modifications bloquées.").foregroundStyle(.secondary) }
                }.navigationTitle("Work")
            }.tabItem { Label("Missions", systemImage: "briefcase") }
            NavigationStack { AcademyView() }.tabItem { Label("Formation", systemImage: "graduationcap") }
            NavigationStack { NativeLiveView(model: live) }.tabItem { Label("Veille", systemImage: "antenna.radiowaves.left.and.right") }
            NavigationStack { List { NavigationLink("Mes appareils") { NativeLiveView(model: live) }; Text("Stockage natif indépendant · migration web non automatique") }.navigationTitle("Réglages") }.tabItem { Label("Réglages", systemImage: "gearshape") }
        }.tint(.primary).preferredColorScheme(.dark)
        .overlay { if showIdent && !reduceMotion { LaunchIdent().transition(.opacity).allowsHitTesting(false) } }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                await live.refresh()
                do { try await Task.sleep(nanoseconds: 15_000_000_000) } catch { break }
            }
        }
        .task(id: reduceMotion) {
            guard showIdent else { return }
            if !reduceMotion { try? await Task.sleep(nanoseconds: 850_000_000) }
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
    private func save() {
        guard loaded, !failed else { return }
        do { stored = try JSONEncoder().encode(missions) }
        catch { failed = true }
    }
}

private struct NativeVek: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var floating = false
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(.white).frame(width: 58, height: 45)
                HStack(spacing: 12) { Circle().fill(.black).frame(width: 6); Circle().fill(.black).frame(width: 6) }
            }.offset(y: floating && !reduced ? -3 : 0)
            VStack(alignment: .leading) { Text("Vek").font(.headline); Text("Votre espace numérique").font(.caption).foregroundStyle(.secondary) }
        }.accessibilityElement(children: .combine)
        .onAppear { if !reduced { withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { floating = true } } }
        .onDisappear { floating = false }
    }
}
