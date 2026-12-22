import SwiftUI
import UniformTypeIdentifiers

struct NativeLocalLiveReportView: View {
    @AppStorage(NativeShellLocale.preferenceKey) private var selection = ""
    @Environment(\.locale) private var locale
    @State private var choosing = false
    @State private var reading = false
    @State private var loaded = false
    @State private var report: NativeLocalLiveReport?
    @State private var pending: NativeLocalLiveReport?
    @State private var clearing = false
    @State private var feedback: String?

    private var language: NativeShellLocale {
        NativeShellLocale.resolve(selection, systemIdentifier: locale.identifier)
    }
    private func tr(_ key: NativeOfflineReportCopy.Key) -> String {
        NativeOfflineReportCopy.text(key, language.identifier)
    }
    private func live(_ key: NativeLiveCopy.Key) -> String {
        NativeLiveCopy.text(key, language.identifier)
    }

    var body: some View {
        VEKAIDSignatureList {
            Section {
                Text(tr(.intro))
                    .foregroundStyle(.secondary)
                Button(tr(.choose)) { choosing = true }
                    .disabled(reading || !loaded)
                    .accessibilityIdentifier("live-report-import")
                if reading { ProgressView() }
                if let feedback { Text(feedback).font(.footnote) }
                if report != nil {
                    Button(tr(.clearCopy), role: .destructive) { clearing = true }
                        .disabled(reading)
                }
            }
            if let report {
                VEKAIDSection(tr(.observation)) {
                    TimelineView(.periodic(from: .now, by: 10)) { context in
                        VStack(alignment: .leading) {
                            if let date = report.observedAt { Text(date.formatted()) }
                            Text(report.isStale(at: context.date)
                                 ? tr(.old)
                                 : tr(.recent))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                VEKAIDSection(live(.hardware)) {
                    ForEach(NativeLocalLiveReport.metrics, id: \.self) { metric in
                        LabeledContent(metricTitle(metric)) {
                            if let value = report.hardware[metric] {
                                Text(value.formatted(.number.precision(.fractionLength(0...2))) +
                                     (metric == "gpu_temperature_c" ? " °C" : " %")).monospacedDigit()
                            } else { Text("—") }
                        }
                    }
                }
                VEKAIDSection(live(.providers)) {
                    ForEach(report.providers, id: \.id) { row in
                        VStack(alignment: .leading) {
                            Text(row.id.title).font(.headline)
                            Text(stateTitle(row.state)).foregroundStyle(.secondary)
                            if let usage = row.used_percent {
                                Text(live(.usage) + " " + usage.formatted() + " %")
                            }
                            if let reset = row.reset_at.flatMap(NativeLocalLiveReport.parseDate) {
                                Text(live(.reset) + " " + reset.formatted())
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(tr(.title))
        .task {
            do {
                report = try NativeLocalLiveReportStore.appStore().load()
                loaded = true
            } catch { failure() }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            feedback = nil
            let previous = report
            Task { @MainActor in
                defer { reading = false }
                do {
                    pending = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        return try NativeLocalLiveReport.decode(NativeLocalLiveReportStore.readBounded(url), previous: previous)
                    }.value
                } catch { failure() }
            }
        }
        .confirmationDialog(tr(.importTitle),
                            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible, presenting: pending) { next in
            Button(tr(.save)) {
                do { report = try NativeLocalLiveReportStore.appStore().apply(next) }
                catch { failure() }
            }
            Button(tr(.cancel), role: .cancel) {}
        } message: { next in
            Text(next.observedAt?.formatted() ?? "")
        }
        .confirmationDialog(tr(.clearTitle),
                            isPresented: $clearing, titleVisibility: .visible) {
            Button(tr(.clearReport), role: .destructive) {
                do {
                    try NativeLocalLiveReportStore.appStore().clear()
                    report = nil
                    feedback = nil
                } catch { failure() }
            }
            Button(tr(.cancel), role: .cancel) {}
        }
    }

    private func failure() {
        feedback = tr(.failure)
    }

    private func metricTitle(_ metric: String) -> String {
        switch metric {
        case "cpu_percent": "CPU"
        case "ram_percent": "RAM"
        case "gpu_percent": "GPU"
        case "gpu_temperature_c": live(.temperature)
        case "vram_percent": "VRAM"
        default: live(.storage)
        }
    }

    private func stateTitle(_ state: NativeLocalLiveReport.ProviderState) -> String {
        switch state {
        case .unknown: live(.unknown)
        case .present: live(.present)
        case .absent: live(.absent)
        case .limited: live(.limited)
        case .available: live(.available)
        case .busy: live(.occupied)
        }
    }
}
