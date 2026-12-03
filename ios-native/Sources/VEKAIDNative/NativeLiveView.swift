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
struct LiveReading: Codable {
    let format: String
    let observed_at: String
    let hardware: [String: Double]
    var date: Date? {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: observed_at) ?? ISO8601DateFormatter().date(from: observed_at)
    }
}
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
    @Published private(set) var reading: LiveReading?
    @Published var status = "Aucun appareil associé"
    @Published private(set) var busy = false
    private let session = URLSession(configuration: .ephemeral, delegate: NoRedirect(), delegateQueue: nil)
    private var generation = 0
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
            try DeviceVault.save(next); generation += 1; credential = next; reading = nil
            status = "Appareil associé"; await refresh()
        } catch { status = "Association impossible. Vérifiez Tailscale et utilisez une invitation neuve." }
    }
    func refresh() async {
        guard let c = credential else { return }
        let ticket = generation
        do {
            let data = try await request(host: c.host, path: "/v1/snapshot", token: c.token)
            let next = try JSONDecoder().decode(LiveReading.self, from: data)
            guard next.format == "vekaid.live.v1", let date = next.date, date.timeIntervalSinceNow <= 60,
                  next.hardware.allSatisfy({ $0.value.isFinite && $0.value >= 0 && $0.value <= ($0.key == "gpu_temperature_c" ? 150 : 100) }) else { throw DeviceError.invalid }
            guard ticket == generation, !Task.isCancelled else { return }
            if let previous = reading?.date, date < previous { throw DeviceError.invalid }
            reading = next; status = "Dernier relevé reçu"
        } catch DeviceError.refused {
            guard ticket == generation else { return }
            status = "Connexion refusée : associez de nouveau cet appareil."
        } catch {
            guard ticket == generation, !Task.isCancelled else { return }
            status = "PC inaccessible. Nouvelle tentative automatique."
        }
    }
    func disconnect() {
        do { try DeviceVault.clear(); generation += 1; credential = nil; reading = nil; status = "Appareil dissocié localement" }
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
    private var reportLabel: String {
        NativeShellLocale.resolve(languageSelection, systemIdentifier: locale.identifier).identifier == "fr"
            ? "Rapport Windows hors ligne" : "Offline Windows report"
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
                    let stale = device.reading?.date.map { context.date.timeIntervalSince($0) >= 120 } ?? true
                    VStack(alignment: .leading, spacing: 12) {
                        if let date = device.reading?.date { Text(date.formatted()).font(.caption); if stale { Text("Relevé ancien").foregroundStyle(.secondary) } }
                        ForEach(["cpu_percent","ram_percent","gpu_percent","gpu_temperature_c","vram_percent","storage_percent"], id: \.self) { key in
                            HStack {
                                Text(["cpu_percent":"CPU","ram_percent":"RAM","gpu_percent":"GPU","gpu_temperature_c":"Température GPU","vram_percent":"VRAM","storage_percent":"Stockage"][key] ?? key)
                                Spacer()
                                if let value = device.reading?.hardware[key] { Text(value.formatted(.number.precision(.fractionLength(0...2))) + (key == "gpu_temperature_c" ? " °C" : " %")).monospacedDigit() } else { Text("—") }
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
