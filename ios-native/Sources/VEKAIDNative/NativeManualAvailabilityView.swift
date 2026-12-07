import SwiftUI
import UniformTypeIdentifiers

struct NativeManualAvailabilityView: View {
    let language: NativeShellLocale
    @State private var report: NativeManualAvailability?
    @State private var picking = false
    @State private var reading = false
    @State private var invalid = false
    @State private var storageError = false
    @State private var candidate: NativeManualAvailability?

    private func tr(_ key: NativeManualAvailabilityCopy.Key) -> String {
        NativeManualAvailabilityCopy.text(key, language)
    }

    private func timestamp(_ date: Date) -> String {
        date.formatted(.dateTime.year().month().day().hour().minute().locale(language.locale))
    }

    var body: some View {
        VEKAIDSignatureList {
            Section {
                Text(tr(.introduction))
                    .foregroundStyle(.secondary)
                Button(tr(.importWeb)) { picking = true }
                    .disabled(reading)
                    .accessibilityIdentifier("manual-availability-import")
                if reading { ProgressView() }
                if invalid {
                    Text(tr(.invalid))
                }
                if storageError {
                    Text(tr(.storageError))
                }
                if let report {
                    LabeledContent(tr(.exported), value: timestamp(report.exportedAt))
                    Button(tr(.clear), role: .destructive) {
                        updateStore { store in
                            try store.clear()
                            self.report = nil
                        }
                    }.disabled(reading)
                } else {
                    Text(tr(.noReport)).foregroundStyle(.secondary)
                }
                if let candidate {
                    LabeledContent(tr(.selected), value: timestamp(candidate.exportedAt))
                    Button(tr(.save)) {
                        updateStore { store in
                            try store.apply(candidate)
                            self.report = candidate
                            self.candidate = nil
                        }
                    }
                    Button(tr(.cancel), role: .cancel) { self.candidate = nil }
                }
            }
            VEKAIDSection(tr(.services)) {
                ForEach(NativeManualAvailability.Service.allCases, id: \.self) { service in
                    let row = report?.observations.first { $0.id == service }
                    VStack(alignment: .leading, spacing: 5) {
                        Text(verbatim: service.title).font(.headline)
                        Text(label(row?.state ?? .unknown))
                        if let at = row?.observedAt {
                            LabeledContent(tr(.observed), value: timestamp(at))
                        }
                        if let reset = row?.resetLocal {
                            LabeledContent(tr(.reset),
                                           value: reset.replacingOccurrences(of: "T", with: " "))
                        }
                        if let note = row?.note, !note.isEmpty { Text(verbatim: note) }
                    }.padding(.vertical, 4)
                }
            }
        }
        .navigationTitle(tr(.title))
        .task {
            updateStore { report = try $0.read() }
        }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            reading = true
            invalid = false
            candidate = nil
            let previous = report?.exportedAt
            Task { @MainActor in
                defer { reading = false }
                do {
                    candidate = try await Task.detached(priority: .userInitiated) {
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        let bytes = try NativeLocalLiveReportStore.readBounded(url, maxBytes: NativeManualAvailability.maxBytes)
                        return try NativeManualAvailability.decode(bytes, previous: previous)
                    }.value
                } catch { invalid = true }
            }
        }
    }

    private func updateStore(_ change: (NativeManualAvailabilityStore) throws -> Void) {
        do {
            try change(NativeManualAvailabilityStore.local())
            storageError = false
        } catch {
            storageError = true
        }
    }

    private func label(_ status: NativeManualAvailability.Status) -> String {
        NativeManualAvailabilityCopy.status(status, language)
    }
}
