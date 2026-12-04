import SwiftUI
import Foundation
import Security
import AVFoundation
import Vision
import PhotosUI

struct DeviceInvitation {
    let host: URL
    let code: String
    init(_ raw: String) throws {
        guard let u = URLComponents(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
              u.scheme == "https", u.host == "vekaid-t-engine.github.io", u.path == "/vekaid-app/",
              u.user == nil, u.password == nil, u.port == nil, u.query == nil,
              let fragment = u.percentEncodedFragment,
              let q = URLComponents(string: "https://local.invalid/?" + fragment),
              let items = q.queryItems,
              items.count == 2, let code = items.first(where: {$0.name == "pair"})?.value,
              code.range(of: "^[A-Za-z0-9_-]{43}$", options: .regularExpression) != nil,
              let rawHost = items.first(where: {$0.name == "pc"})?.value,
              let host = Self.validHost(rawHost) else { throw DeviceError.invalid }
        self.host = host; self.code = code
    }
    static func validHost(_ raw: String) -> URL? {
        guard let u = URLComponents(string: raw), u.scheme == "https",
              let h = u.host, h.hasSuffix(".ts.net"), u.user == nil, u.password == nil,
              u.port == nil, u.query == nil, u.fragment == nil, ["", "/"].contains(u.path) else { return nil }
        return u.url
    }
}
enum DeviceError: Error { case invalid, refused, unavailable, storage }
struct DeviceCredential: Codable { let host: URL; let token: String }
enum DeviceVault {
    static let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "com.vekaid.app.live", kSecAttrAccount as String: "device"]
    static func load() -> DeviceCredential? {
        var q = query; q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess, let d = item as? Data else { return nil }
        return try? JSONDecoder().decode(DeviceCredential.self, from: d)
    }
    static func save(_ credential: DeviceCredential) throws {
        let d = try JSONEncoder().encode(credential)
        let result = SecItemUpdate(query as CFDictionary, [kSecValueData as String: d] as CFDictionary)
        if result == errSecSuccess { return }
        guard result == errSecItemNotFound else { throw DeviceError.storage }
        var q = query; q[kSecValueData as String] = d
        q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        guard SecItemAdd(q as CFDictionary, nil) == errSecSuccess else { throw DeviceError.storage }
    }
    static func clear() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw DeviceError.storage }
    }
}
final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}
@MainActor final class LiveDevice: ObservableObject {
    @Published private(set) var credential = DeviceVault.load()
    @Published private var observations = NativeBridgeReading()
    var reading: NativeLocalLiveReport? { observations.current }
    @Published var status = "Aucun appareil associé"
    @Published private(set) var busy = false
    private let session = URLSession(configuration: .ephemeral, delegate: NoRedirect(), delegateQueue: nil)
    private var generation = 0
    private var refreshingGeneration: Int?
    private func request(host: URL, path: String, token: String? = nil, code: String? = nil) async throws -> Data {
        guard let base = DeviceInvitation.validHost(host.absoluteString), let url = URL(string: path, relativeTo: base)?.absoluteURL else { throw DeviceError.invalid }
        var r = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        r.setValue("https://vekaid-t-engine.github.io", forHTTPHeaderField: "Origin")
        if let token { r.setValue("Bearer " + token, forHTTPHeaderField: "Authorization") }
        if let code { r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type"); r.httpBody = try JSONEncoder().encode(["code":code]) }
        let (bytes, response) = try await session.bytes(for: r)
        guard let http = response as? HTTPURLResponse else { throw DeviceError.unavailable }
        if http.statusCode == 401 { throw DeviceError.refused }
        guard http.statusCode == 200 else { throw DeviceError.unavailable }
        var data = Data()
        for try await byte in bytes { guard data.count < 65536 else { throw DeviceError.invalid }; data.append(byte) }
        return data
    }
    func pair(_ raw: String) async {
        guard !busy else { return }; busy = true; defer { busy = false }
        do {
            let invite = try DeviceInvitation(raw)
            let data = try await request(host: invite.host, path: "/v1/pair", code: invite.code)
            let response = try JSONDecoder().decode([String:String].self, from: data)
            guard let token = response["credential"], token.range(of: "^[A-Za-z0-9_-]{43}$", options: .regularExpression) != nil else { throw DeviceError.invalid }
            let next = DeviceCredential(host: invite.host, token: token)
            try DeviceVault.save(next); generation += 1; credential = next; observations.reset()
            status = "Appareil associé"; await refresh(whenPairing: true)
        } catch { status = "Association impossible. Vérifiez Tailscale et utilisez une invitation neuve." }
    }
    func refresh(whenPairing: Bool = false) async {
        guard (!busy || whenPairing), let c = credential,
              !observations.requiresNewInvitation, refreshingGeneration != generation else { return }
        let ticket = generation
        refreshingGeneration = ticket
        defer { if refreshingGeneration == ticket { refreshingGeneration = nil } }
        do {
            let data = try await request(host: c.host, path: "/v1/snapshot", token: c.token)
            guard ticket == generation, !Task.isCancelled else { return }
            try observations.receive(data)
            status = "Dernier relevé reçu"
        } catch DeviceError.refused {
            guard ticket == generation, !Task.isCancelled else { return }
            // A definitive 401 invalidates the displayed data and stops retries of that key.
            // If Keychain is temporarily unavailable, retain the removal control, never retry it in memory.
            observations.invalidateCredential()
            generation += 1
            do {
                try DeviceVault.clear()
                credential = nil
                status = "Clé de lecture refusée ou expirée. Utilisez une nouvelle invitation."
            } catch {
                status = "Clé de lecture refusée. Dissociez l’appareil pour effacer la clé du trousseau."
            }
        } catch {
            guard ticket == generation, !Task.isCancelled else { return }
            status = "PC inaccessible. Nouvelle tentative automatique."
        }
    }
    func disconnect() {
        do { try DeviceVault.clear(); generation += 1; credential = nil; observations.reset(); status = "Appareil dissocié localement" }
        catch { status = "Impossible d’effacer le trousseau" }
    }
}
struct NativeLiveView: View {
    @StateObject private var device = LiveDevice()
    @State private var invitation = ""
    @State private var photo: PhotosPickerItem?
    @State private var showCameraScanner = false
    @AppStorage(NativeShellLocale.preferenceKey) private var languageSelection = ""
    @Environment(\.locale) private var locale
    private var fr: Bool { NativeShellLocale.resolve(languageSelection, systemIdentifier: locale.identifier).identifier == "fr" }
    private var reportLabel: String { fr ? "Rapport Windows hors ligne" : "Offline Windows report" }

    private func providerState(_ value: NativeLocalLiveReport.ProviderState) -> String {
        switch value {
        case .unknown: return fr ? "Inconnu" : "Unknown"
        case .present: return fr ? "Processus détecté · activité inconnue" : "Process detected · activity unknown"
        case .absent: return fr ? "Processus non détecté" : "Process not detected"
        case .limited: return fr ? "Signalé limité" : "Reported limited"
        case .available: return fr ? "Signalé disponible" : "Reported available"
        case .busy: return fr ? "Signalé occupé" : "Reported busy"
        }
    }

    private func metricTitle(_ key: String) -> String {
        switch key {
        case "cpu_percent": return "CPU"
        case "ram_percent": return "RAM"
        case "gpu_percent": return "GPU"
        case "gpu_temperature_c": return fr ? "Température GPU" : "GPU temperature"
        case "vram_percent": return "VRAM"
        default: return fr ? "Stockage" : "Storage"
        }
    }
    @Environment(\.scenePhase) private var phase
    var body: some View {
        List {
            Section("Connexion privée · lecture seule") {
                Text(device.status).font(.subheadline)
                if let c = device.credential { Text(c.host.host ?? "").font(.caption); Button("Dissocier cet appareil", role: .destructive) { device.disconnect() }.disabled(device.busy) }
                SecureField("Lien d’invitation privé", text: $invitation).autocorrectionDisabled().textInputAutocapitalization(.never)
                Button("Scanner un QR avec la caméra") { showCameraScanner = true }
                    .disabled(device.busy || photo != nil)
                PhotosPicker("Lire un QR depuis une photo", selection: $photo, matching: .images)
                Button("Associer cet appareil") { let value = invitation; invitation = ""; Task { await device.pair(value) } }.disabled(invitation.isEmpty || device.busy)
            }
            Section {
                NavigationLink { NativeLocalLiveReportView() } label: {
                    Label(reportLabel, systemImage: "doc.badge.clock")
                }
                .accessibilityIdentifier("live-local-report")
            }
            Section("Matériel") {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let stale = device.reading?.isStale(at: context.date) ?? true
                    VStack(alignment: .leading, spacing: 12) {
                        if let date = device.reading?.observedAt {
                            Text(date.formatted()).font(.caption)
                            if stale { Text("Relevé ancien").foregroundStyle(.secondary) }
                        }
                        ForEach(NativeLocalLiveReport.metrics, id: \.self) { key in
                            HStack {
                                Text(metricTitle(key))
                                Spacer()
                                if let value = device.reading?.hardware[key] {
                                    Text(value.formatted(.number.precision(.fractionLength(0...2))) +
                                         (key == "gpu_temperature_c" ? " °C" : " %")).monospacedDigit()
                                } else { Text("—") }
                            }
                        }
                    }
                }
            }
            if let reading = device.reading, !reading.providers.isEmpty {
                Section(fr ? "Observations des outils" : "Tool observations") {
                    Text(fr ? "États déclarés par le PC au moment du relevé ; ne prouvent pas l’activité d’un compte."
                            : "Reported by the PC at snapshot time; does not prove account activity.")
                        .font(.footnote).foregroundStyle(.secondary)
                    ForEach(reading.providers, id: \.id) { row in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(row.id.title).font(.headline)
                            Text(providerState(row.state)).foregroundStyle(.secondary)
                            if let usage = row.used_percent {
                                Text((fr ? "Utilisation déclarée :" : "Reported usage:") + " " + usage.formatted() + " %")
                            }
                            if let reset = row.reset_at.flatMap(NativeLocalLiveReport.parseDate) {
                                Text((fr ? "Renouvellement annoncé :" : "Reported reset:") + " " + reset.formatted())
                            }
                        }
                    }
                }
            }
        }.navigationTitle("Live Intelligence")
        .task(id: phase) {
            guard phase == .active else { return }
            while !Task.isCancelled { await device.refresh(); do { try await Task.sleep(nanoseconds: 15_000_000_000) } catch { return } }
        }
        .sheet(isPresented: $showCameraScanner) {
            NativeInvitationScanner { value in
                invitation = value
                device.status = "Invitation détectée. Confirmez l’association."
                showCameraScanner = false
            }
        }
        .onChange(of: photo) { item in
            guard let item else { return }
            Task {
                defer { photo = nil }
                guard let data = try? await item.loadTransferable(type: Data.self), data.count <= 15_000_000 else { return }
                let request = VNDetectBarcodesRequest(); request.symbologies = [.qr]
                guard (try? VNImageRequestHandler(data: data).perform([request])) != nil,
                      let results = request.results, results.count == 1,
                      let value = NativeInvitationCandidate.accepted(results.first?.payloadStringValue)
                else { device.status = "QR non reconnu"; return }
                invitation = value; device.status = "Invitation détectée. Confirmez l’association."
            }
        }
    }
}
