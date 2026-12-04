import AVFoundation
import SwiftUI
import VisionKit

struct NativeInvitationScanner: View {
    let language: NativeShellLocale
    private func copy(_ key: NativeLiveCopy.Key) -> String { NativeLiveCopy.text(key, language.identifier) }
    let onCode: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var cameraAuthorized: Bool?
    @State private var scannerUnavailable = false
    @State private var invalidCode = false

    var body: some View {
        NavigationStack {
            Group {
                if !DataScannerViewController.isSupported {
                    fallback
                } else if cameraAuthorized == nil {
                    ProgressView(copy(.cameraPermission))
                } else if cameraAuthorized == true && DataScannerViewController.isAvailable && !scannerUnavailable {
                    VStack(spacing: 0) {
                        Text(invalidCode ? copy(.invalidQR) : copy(.scannerInstruction))
                            .font(.subheadline)
                            .padding()
                        ScannerController(onCode: onCode, onUnavailable: { scannerUnavailable = true },
                                          onInvalidCode: { invalidCode = true })
                    }
                } else {
                    fallback
                }
            }
            .navigationTitle(copy(.scannerTitle))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(copy(.closeScanner)) { dismiss() } } }
        }
        .task {
            guard DataScannerViewController.isSupported else { return }
            switch AVCaptureDevice.authorizationStatus(for: .video) {
            case .authorized: cameraAuthorized = true
            case .notDetermined:
                let approved = await AVCaptureDevice.requestAccess(for: .video)
                guard !Task.isCancelled else { return }
                cameraAuthorized = approved
            default: cameraAuthorized = false
            }
        }
    }

    private var fallback: some View {
        Text(copy(.scannerUnavailable))
            .padding()
    }
}

private struct ScannerController: UIViewControllerRepresentable {
    let onCode: (String) -> Void
    let onUnavailable: () -> Void
    let onInvalidCode: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onCode: onCode, onInvalidCode: onInvalidCode) }
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        do {
            try scanner.startScanning()
        } catch {
            // Defer SwiftUI state updates until this representable update completes.
            Task { @MainActor in onUnavailable() }
        }
        return scanner
    }
    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {}
    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let onCode: (String) -> Void
        private let onInvalidCode: () -> Void
        private var consumed = false

        init(onCode: @escaping (String) -> Void, onInvalidCode: @escaping () -> Void) {
            self.onCode = onCode
            self.onInvalidCode = onInvalidCode
        }

        func dataScanner(_ scanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            guard !consumed, case .barcode(let barcode) = item else { return }
            guard let value = NativeInvitationCandidate.accepted(barcode.payloadStringValue) else {
                onInvalidCode()
                return
            }
            consumed = true
            scanner.stopScanning()
            onCode(value)
        }
    }
}
