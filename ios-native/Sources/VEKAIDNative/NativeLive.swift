import Foundation
import Security
import SwiftUI

struct NativeInvitation {
    let endpoint: URL
    let code: String
    init?(_ raw: String) {
        guard let link = URLComponents(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
              link.scheme == "https", link.host == "vekaid-t-engine.github.io",
              link.path == "/vekaid-app/", let fragment = link.fragment,
              let fields = URLComponents(string: "?" + fragment)?.queryItems,
              fields.count == 2,
              let code = fields.first(where: { $0.name == "pair" })?.value,
              code.range(of: "^[A-Za-z0-9_-]{43}$", options: .regularExpression) != nil,
              let pc = fields.first(where: { $0.name == "pc" })?.value,
              let endpoint = Self.endpoint(pc) else { return nil }
        self.endpoint = endpoint
        self.code = code
    }
    static func endpoint(_ raw: String) -> URL? {
        guard let c = URLComponents(string: raw), c.scheme == "https",
              let host = c.host, host.hasSuffix(".ts.net"), host.count > 7,
              c.user == nil, c.password == nil, c.port == nil || c.port == 443,
              c.query == nil, c.fragment == nil, c.path.isEmpty || c.path == "/" else { return nil }
        return c.url
    }
}
struct NativeDevice: Codable {
    let endpoint: URL
    let credential: String
}
enum NativeKeychain {
    static let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.vekaid.app.live", kSecAttrAccount as String: "device"]
    static func load() -> NativeDevice? {
        var q = query
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(NativeDevice.self, from: data)
    }
    static func save(_ device: NativeDevice) throws {
        let data = try JSONEncoder().encode(device)
        let attrs: [String: Any] = [kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let status = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
        if status == errSecItemNotFound {
            let result = SecItemAdd(query.merging(attrs) { _, new in new } as CFDictionary, nil)
            guard result == errSecSuccess else { throw NativeError.storage }
        } else if status != errSecSuccess { throw NativeError.storage }
    }
    static func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw NativeError.storage }
    }
}
enum NativeError: Error { case invalid, rejected, network, storage }
struct NativeSnapshot: Decodable {
    struct Provider: Decodable, Identifiable { let id: String; let state: String }
    let format: String
    let observed_at: String
    let providers: [Provider]
    let hardware: [String: Double]
    var observed: Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: observed_at) ?? ISO8601DateFormatter().date(from: observed_at)
    }
}
final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}
@MainActor final class NativeLiveModel: ObservableObject {
    @Published private(set) var device = NativeKeychain.load()
    @Published private(set) var snapshot: NativeSnapshot?
    @Published private(set) var status = "Non associé"
    @Published private(set) var busy = false
    private let session = URLSession(configuration: .ephemeral, delegate: NoRedirect(), delegateQueue: nil)
    private var generation = UUID()
    private func request(_ endpoint: URL, path: String, credential: String? = nil, code: String? = nil) async throws -> Data {
        guard NativeInvitation.endpoint(endpoint.absoluteString) != nil else { throw NativeError.invalid }
        var req = URLRequest(url: endpoint.appendingPathComponent(path), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        if let credential { req.setValue("Bearer " + credential, forHTTPHeaderField: "Authorization") }
        if let code {
            req.httpMethod = "POST"
            req.setValue("https://vekaid-t-engine.github.io", forHTTPHeaderField: "Origin")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: ["code": code])
        }
        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw NativeError.network }
        if http.statusCode == 401 { throw NativeError.rejected }
        guard http.statusCode == 200, data.count <= 65536 else { throw NativeError.network }
        return data
    }
    func pair(_ raw: String) async {
        guard !busy, let invite = NativeInvitation(raw) else { status = "Invitation invalide"; return }
        busy = true
        defer { busy = false }
        do {
            struct Reply: Decodable { let credential: String }
            let data = try await request(invite.endpoint, path: "v1/pair", code: invite.code)
            let reply = try JSONDecoder().decode(Reply.self, from: data)
            guard reply.credential.range(of: "^[A-Za-z0-9_-]{43}$", options: .regularExpression) != nil else { throw NativeError.invalid }
            let new = NativeDevice(endpoint: invite.endpoint, credential: reply.credential)
            try NativeKeychain.save(new)
            generation = UUID()
            device = new
            snapshot = nil
            await refresh()
        } catch { status = "Appairage impossible. Vérifier Tailscale et générer une nouvelle invitation." }
    }
    func refresh() async {
        guard let device else { status = "Non associé"; return }
        let current = generation
        do {
            let data = try await request(device.endpoint, path: "v1/snapshot", credential: device.credential)
            let report = try JSONDecoder().decode(NativeSnapshot.self, from: data)
            guard report.format == "vekaid.live.v1", let observed = report.observed,
                  observed.timeIntervalSinceNow <= 60 else { throw NativeError.invalid }
            guard current == generation, !Task.isCancelled else { return }
            snapshot = report
            status = Date().timeIntervalSince(observed) > 120 ? "Relevé ancien" : "Connexion privée"
        } catch NativeError.rejected {
            guard current == generation, !Task.isCancelled else { return }
            status = "Accès expiré ou révoqué. Réassocier cet appareil."
        } catch {
            guard current == generation, !Task.isCancelled else { return }
            status = "Hors ligne — dernier relevé uniquement"
        }
    }
    func forget() {
        do { try NativeKeychain.remove(); generation = UUID(); device = nil; snapshot = nil; status = "Non associé" }
        catch { status = "Impossible de supprimer la clé locale" }
    }
}
@MainActor struct NativeLiveView: View {
    @ObservedObject var model: NativeLiveModel
    @State private var invitation = ""
    @State private var showScanner = false
    private let metrics = [("CPU","cpu_percent"),("RAM","ram_percent"),("GPU","gpu_percent"),("Température GPU","gpu_temperature_c"),("VRAM","vram_percent"),("Stockage","storage_percent")]
    var body: some View {
        List {
            Section("Connexion privée") {
                Text(model.status)
                if let report = model.snapshot, let observed = report.observed {
                    Text("Dernier relevé : " + observed.formatted(date: .abbreviated, time: .standard)).font(.caption)
                }
                Button("Scanner une invitation") { showScanner = true }.disabled(model.busy)
                SecureField("Lien d’invitation privé", text: $invitation).textContentType(.none).autocorrectionDisabled().textInputAutocapitalization(.never)
                Button("Associer cet appareil") {
                    let value = invitation
                    invitation = ""
                    Task { await model.pair(value) }
                }.disabled(invitation.isEmpty || model.busy)
                if model.device != nil { Button("Oublier cet appareil", role: .destructive) { model.forget() }.disabled(model.busy) }
            }
            Section("Matériel") {
                ForEach(metrics.indices, id: \.self) { index in
                    let entry = metrics[index]
                    HStack { Text(entry.0); Spacer()
                        if let value = model.snapshot?.hardware[entry.1], value.isFinite, value >= 0, value <= (entry.1 == "gpu_temperature_c" ? 150 : 100) {
                            Text(value.formatted(.number.precision(.fractionLength(0...1))) + (entry.1 == "gpu_temperature_c" ? " °C" : " %")).monospacedDigit()
                        } else { Text("—").foregroundStyle(.secondary) }
                    }
                }
            }
            Section("IA / Agents") {
                ForEach(model.snapshot?.providers ?? []) { provider in
                    HStack { Text(provider.id); Spacer(); Text(provider.state).foregroundStyle(.secondary) }
                }
                if model.snapshot == nil { Text("Aucune observation") }
            }
        }
        .navigationTitle("Live Intelligence")
        .refreshable { await model.refresh() }
        .sheet(isPresented: $showScanner) {
            NativeInvitationScanner { value in
                showScanner = false
                Task { await model.pair(value) }
            }
        }
    }
}
