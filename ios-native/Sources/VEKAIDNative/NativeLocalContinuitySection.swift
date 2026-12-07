import Foundation
import Network
import SwiftUI

struct NativeLocalContinuitySection: View {
    private typealias Value = NativeTodaySummary.Value
    let language: NativeShellLocale
    let missions: NativeTodaySummary.Value
    @State private var evidence = NativeTodaySummary.Value.loading
    @State private var reviews = NativeTodaySummary.Value.loading
    @State private var path = NativeLocalContinuity.Path.checking

    private func copy(_ key: NativeLocalContinuity.Copy) -> String {
        NativeLocalContinuity.text(key, language.identifier)
    }
    private var networkLabel: String {
        switch path {
        case .checking: return copy(.checking)
        case .connected: return copy(.connected)
        case .offline: return copy(.offline)
        }
    }

    var body: some View {
        Section(copy(.title)) {
            count(language.text(.missions), value: missions)
                .accessibilityIdentifier("native-health-missions")
            count(NativeTodaySummary.text(.evidence, language.identifier), value: evidence)
                .accessibilityIdentifier("native-health-evidence")
            count(copy(.reviews), value: reviews)
                .accessibilityIdentifier("native-health-academy")
            LabeledContent(copy(.deviceNetwork), value: networkLabel)
                .accessibilityIdentifier("native-health-network")
            Text(copy(.scope)).font(.footnote).foregroundStyle(.secondary)
        }
        .task {
            let counts = await Task.detached(priority: .utility) { Self.readCounts() }.value
            guard !Task.isCancelled else { return }
            evidence = counts.0; reviews = counts.1
        }
        .task {
            path = .checking
            for await status in Self.pathChanges() {
                guard !Task.isCancelled else { return }
                path = status
            }
        }
    }

    private func count(_ title: String, value: Value) -> some View {
        LabeledContent(title) {
            switch value {
            case .count(let n): Text(verbatim: n.formatted(.number.locale(language.locale))).monospacedDigit()
            case .loading: ProgressView().accessibilityLabel(Text(title))
            case .unavailable: Text(language.text(.storageUnavailable))
            }
        }
    }

    private nonisolated static func readCounts() -> (Value, Value) {
        // The active account's files (NativeAccounts.personalFolder), like the stores themselves.
        guard let local = try? NativeAccounts.personalFolder("VEKAID-Local"),
              let academy = try? NativeAccounts.personalFolder("VEKAIDAcademy")
        else { return (.unavailable, .unavailable) }
        let evidence = local.appendingPathComponent("skill-evidence-v1.json")
        let reviewFile = academy.appendingPathComponent("progress-v1.json")
        return (NativeLocalContinuity.count { try NativeEvidenceStore(path: evidence).load().count },
                NativeLocalContinuity.count { try AcademyProgress.read(at: reviewFile).reviews.count })
    }

    private nonisolated static func pathChanges() -> AsyncStream<NativeLocalContinuity.Path> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { path in
                continuation.yield(path.status == .satisfied ? .connected : .offline)
            }
            continuation.onTermination = { _ in monitor.cancel() }
            monitor.start(queue: DispatchQueue(label: "com.vekaid.app.network-path"))
        }
    }
}
