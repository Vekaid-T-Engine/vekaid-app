#if os(iOS) && canImport(ActivityKit)
import ActivityKit
import SwiftUI

@available(iOS 16.2, *)
struct AcademyLiveControl: View {
    let answered: Int
    let total: Int
    let french: Bool
    @State private var active: Activity<AcademyLiveAttributes>?
    @State private var failed = false

    private var content: ActivityContent<AcademyLiveAttributes.ContentState> {
        ActivityContent(state: .init(answered: answered, total: total),
                        staleDate: Date().addingTimeInterval(3600))
    }

    var body: some View {
        Button {
            if active != nil { stop() } else { start() }
        } label: {
            Label(active == nil
                  ? (french ? "Afficher la progression sur l’écran verrouillé" : "Show progress on Lock Screen")
                  : (french ? "Arrêter le suivi en direct" : "Stop Live Activity"),
                  systemImage: active == nil ? "livephoto" : "livephoto.slash")
        }
        .onChange(of: content.state) { _ in
            guard let activity = active else { return }
            let next = content
            Task { await activity.update(next) }
        }
        .task(id: active?.id) {
            guard let activity = active else { return }
            for await status in activity.activityStateUpdates {
                guard !Task.isCancelled, active?.id == activity.id else { return }
                if status == .dismissed || status == .ended {
                    active = nil
                    return
                }
            }
        }
        .onDisappear { stop() }
        .alert(french ? "Suivi en direct indisponible" : "Live Activity unavailable", isPresented: $failed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(french ? "Vérifie les autorisations des activités en direct pour VEKAID." : "Check Live Activities permissions for VEKAID.")
        }
    }

    private func start() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled, total > 0 else { failed = true; return }
        do {
            active = try Activity.request(attributes: AcademyLiveAttributes(french: french),
                                          content: content, pushType: nil)
        } catch { failed = true }
    }

    private func stop() {
        guard let activity = active else { return }
        active = nil
        let last = content
        Task { await activity.end(last, dismissalPolicy: .immediate) }
    }
}
#endif
