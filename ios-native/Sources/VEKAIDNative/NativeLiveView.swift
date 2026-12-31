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
enum DeviceError: Error { case invalid, refused, unavailable, timedOut, storage }
struct DeviceCredential: Codable { let host: URL; let token: String }
enum DeviceVault {
    /// Per account (NativeAccounts): the guest keeps today's item.
    static var query: [String: Any] { [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "com.vekaid.app.live",
                                       kSecAttrAccount as String: NativeAccounts.activeSpace().keychainAccount("device")] }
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
    private let owner = NativeAccountLoadToken()
    @Published private(set) var credential = DeviceVault.load()
    @Published private(set) var pairingRevision = 0
    @Published private var observations = NativeBridgeReading()
    var reading: NativeLocalLiveReport? { observations.current }
    enum Status {
        case idle, paired, received, unavailable, timedOut, keyRejected, keyRemovalFailed, disconnected, pairFailed
    }
    @Published private(set) var status: Status = .idle
    @Published private(set) var busy = false
    private nonisolated let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 20
        return URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
    }()
    private var generation = NativeLiveRequestEpoch()
    @Published private var refreshingGeneration: Int?
    private var retry = NativeBridgeRetry()
    @Published private(set) var paused = false
    @Published private(set) var visible = false
    private var operation: Task<Void, Never>?

    func setVisible(_ value: Bool) {
        let active = value && owner.matchesCurrent()
        guard visible != active else { return }
        visible = active
        if visible && credential == nil && !observations.requiresNewInvitation,
           let saved = DeviceVault.load(), DeviceInvitation.validHost(saved.host.absoluteString) != nil {
            credential = saved
            retry.recovered()
            status = .idle
        }
        if !visible {
            generation.advance()
            operation?.cancel()
            operation = nil
            busy = false
        }
    }

    func togglePolling() {
        guard visible, !busy, credential != nil, !observations.requiresNewInvitation else { return }
        generation.advance()
        operation?.cancel()
        operation = nil
        paused.toggle()
        if !paused { retry.recovered() }
    }

    func manualRefresh() {
        guard canRefresh, owner.matchesCurrent() else { return }
        let ticket = generation.value
        operation = Task {
            guard !Task.isCancelled, self.generation.isCurrent(ticket), self.canRefresh else { return }
            await self.refresh()
        }
    }

    func submit(_ raw: String) {
        guard visible, !busy else { return }
        operation?.cancel()
        operation = Task { await self.pair(raw) }
    }

    private var pollingPolicy: NativeLivePollingPolicy {
        NativeLivePollingPolicy(visible: visible, paused: paused, hasCredential: credential != nil,
                                requiresNewInvitation: observations.requiresNewInvitation, busy: busy,
                                refreshing: generation.isCurrent(refreshingGeneration))
    }
    var canRefresh: Bool { pollingPolicy.canRefresh }
    var canToggle: Bool { pollingPolicy.canToggle }
    var shouldPoll: Bool { pollingPolicy.shouldPoll }
    var refreshDelay: UInt64 { retry.delayNanoseconds }
    private nonisolated func request(host: URL, path: String, token: String? = nil, code: String? = nil) async throws -> Data {
        guard let base = DeviceInvitation.validHost(host.absoluteString), let url = URL(string: path, relativeTo: base)?.absoluteURL else { throw DeviceError.invalid }
        var r = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        r.setValue("https://vekaid-t-engine.github.io", forHTTPHeaderField: "Origin")
        if let token { r.setValue("Bearer " + token, forHTTPHeaderField: "Authorization") }
        if let code { r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type"); r.httpBody = try JSONEncoder().encode(["code":code]) }
        do {
            let (bytes, response) = try await session.bytes(for: r)
            guard let http = response as? HTTPURLResponse else { throw DeviceError.unavailable }
            if http.statusCode == 401 { throw DeviceError.refused }
            guard http.statusCode == 200 else { throw DeviceError.unavailable }
            var data = Data()
            for try await byte in bytes { guard data.count < 65536 else { throw DeviceError.invalid }; data.append(byte) }
            return data
        } catch let error as URLError where error.code == .timedOut {
            throw DeviceError.timedOut
        }
    }
    func pair(_ raw: String) async {
        guard visible, owner.matchesCurrent(), !busy, !Task.isCancelled else { return }
        // Ignore an outstanding snapshot from the previous PC, including a late 401.
        generation.advance()
        let ticket = generation.value
        var paired = false
        busy = true
        defer { if !Task.isCancelled, paired || generation.isCurrent(ticket) { busy = false } }
        do {
            let invite = try DeviceInvitation(raw)
            let data = try await request(host: invite.host, path: "/v1/pair", code: invite.code)
            guard owner.matchesCurrent(), generation.isCurrent(ticket), visible, !Task.isCancelled else { return }
            let response = try JSONDecoder().decode([String:String].self, from: data)
            guard let token = response["credential"], token.range(of: "^[A-Za-z0-9_-]{43}$", options: .regularExpression) != nil else { throw DeviceError.invalid }
            let next = DeviceCredential(host: invite.host, token: token)
            try DeviceVault.save(next); paired = true; paused = false; generation.advance()
            credential = next; observations.reset(); retry.recovered()
            pairingRevision += 1
            status = .paired; await refresh(whenPairing: true)
        } catch {
            guard owner.matchesCurrent(), generation.isCurrent(ticket), !Task.isCancelled else { return }
            if case DeviceError.timedOut = error { status = .timedOut }
            else if (error as? URLError)?.code == .timedOut { status = .timedOut }
            else { status = .pairFailed }
        }
    }
    func refresh(whenPairing: Bool = false) async {
        guard owner.matchesCurrent(), shouldPoll, !Task.isCancelled, (!busy || whenPairing), let c = credential,
              !observations.requiresNewInvitation, !generation.isCurrent(refreshingGeneration) else { return }
        let ticket = generation.value
        refreshingGeneration = ticket
        defer { if refreshingGeneration == ticket { refreshingGeneration = nil } }
        do {
            let data = try await request(host: c.host, path: "/v1/snapshot", token: c.token)
            guard owner.matchesCurrent(), generation.isCurrent(ticket), !Task.isCancelled else { return }
            try observations.receive(data)
            retry.recovered()
            status = .received
        } catch DeviceError.refused {
            guard owner.matchesCurrent(), generation.isCurrent(ticket), !Task.isCancelled else { return }
            // A definitive 401 invalidates the displayed data and stops retries of that key.
            // If Keychain is temporarily unavailable, retain the removal control, never retry it in memory.
            observations.invalidateCredential()
            generation.advance()
            do {
                try DeviceVault.clear()
                credential = nil
                status = .keyRejected
            } catch {
                status = .keyRemovalFailed
            }
        } catch DeviceError.timedOut {
            guard owner.matchesCurrent(), generation.isCurrent(ticket), !Task.isCancelled else { return }
            retry.failed()
            status = .timedOut
        } catch {
            guard owner.matchesCurrent(), generation.isCurrent(ticket), !Task.isCancelled else { return }
            retry.failed()
            status = .unavailable
        }
    }
    func disconnect() {
        guard owner.matchesCurrent() else { return }
        generation.advance()
        operation?.cancel()
        operation = nil
        busy = false
        paused = false
        observations.invalidateCredential()
        retry.recovered()
        do { try DeviceVault.clear(); credential = nil; observations.reset(); status = .disconnected }
        catch { status = .keyRemovalFailed }
    }
}
struct NativeLiveView: View {
    @StateObject private var device = LiveDevice()
    @State private var onScreen = false
    @State private var pollDeadline: Date?
    @State private var pollSession = UUID()
    private static let nextRetry = [
        "fr": "Prochaine tentative automatique",
        "en": "Next automatic retry",
        "de": "Nächster automatischer Versuch",
        "es": "Próximo reintento automático",
        "it": "Prossimo tentativo automatico",
        "pt": "Próxima tentativa automática",
        "nl": "Volgende automatische poging",
        "ar": "المحاولة التلقائية التالية",
        "hi": "अगला स्वचालित प्रयास",
        "ru": "Следующая автоматическая попытка",
        "ja": "次の自動再試行",
        "ko": "다음 자동 재시도",
        "tr": "Sonraki otomatik deneme",
        "vi": "Lần tự động thử lại tiếp theo",
        "id": "Percobaan otomatis berikutnya",
        "zh-Hans": "下次自动重试",
    ]
    @State private var invitation = ""
    @State private var qrStatus: Bool?
    @State private var photo: PhotosPickerItem?
    @State private var showCameraScanner = false
    @State private var showManualPairing = false
    @State private var showReplacement = false
    @State private var scanRevision = UUID()
    private func clearPendingInvitation() {
        scanRevision = UUID()
        invitation = ""
        photo = nil
        qrStatus = nil
        showManualPairing = false
        showCameraScanner = false
    }
    @AppStorage(NativeShellLocale.preferenceKey) private var languageSelection = ""
    @Environment(\.locale) private var locale
    private var language: NativeShellLocale { NativeShellLocale.resolve(languageSelection, systemIdentifier: locale.identifier) }
    private func copy(_ key: NativeLiveCopy.Key) -> String { NativeLiveCopy.text(key, language.identifier) }

    @State private var metricFocus: String?
    @Environment(\.accessibilityReduceMotion) private var metricSystemMotion
    @Environment(\.vekaidReduceMotion) private var metricAppMotion
    private var sessionLabels: NativeLiveSessionLabels { .localized(language.identifier) }
    private static let setupCopy: [String: [String]] = [
        "fr": ["Associer un autre PC","Installer et connecter un PC Windows","Autres méthodes de connexion","Association conservée. Vérifie Connect et Tailscale. L’écran réessaie automatiquement, sans nouveau QR."],
        "en": ["Pair another PC","Set up and connect a Windows PC","Other pairing methods","Pairing saved. Check Connect and Tailscale. This screen retries automatically without another QR code."],
        "de": ["Anderen PC koppeln","Windows-PC einrichten und verbinden","Andere Kopplungsmethoden","Kopplung gespeichert. Prüfe Connect und Tailscale. Die Verbindung wird automatisch ohne neuen QR-Code erneut versucht."],
        "es": ["Vincular otro PC","Configurar y conectar un PC Windows","Otros métodos de vinculación","Vinculación guardada. Comprueba Connect y Tailscale. Se volverá a intentar automáticamente sin otro código QR."],
        "pt": ["Emparelhar outro PC","Configurar e conectar um PC Windows","Outras formas de conexão","Emparelhamento salvo. Verifique o Connect e o Tailscale. Uma nova tentativa será feita automaticamente sem outro código QR."],
        "it": ["Abbina un altro PC","Configura e collega un PC Windows","Altri metodi di abbinamento","Abbinamento salvato. Controlla Connect e Tailscale. Nuovo tentativo automatico senza un altro codice QR."],
        "nl": ["Andere pc koppelen","Een Windows-pc instellen en verbinden","Andere koppelmethoden","Koppeling bewaard. Controleer Connect en Tailscale. Er volgt automatisch een nieuwe poging zonder nieuwe QR-code."],
        "ru": ["Подключить другой ПК","Настроить и подключить ПК с Windows","Другие способы подключения","Сопряжение сохранено. Проверьте Connect и Tailscale. Повторная попытка выполняется автоматически без нового QR-кода."],
        "ar": ["إقران حاسوب آخر","إعداد حاسوب Windows وتوصيله","طرق إقران أخرى","حُفظ الاقتران. تحقق من Connect وTailscale. ستُعاد المحاولة تلقائيًا دون رمز QR جديد."],
        "hi": ["दूसरा पीसी जोड़ें","Windows पीसी सेट अप करें और जोड़ें","जोड़ने के अन्य तरीके","पेयरिंग सहेजी गई है। Connect और Tailscale जाँचें। नए QR कोड के बिना अपने आप फिर से प्रयास होगा।"],
        "ja": ["別の PC とペアリング","Windows PC を設定して接続","その他のペアリング方法","ペアリングは保存済みです。Connect と Tailscale を確認してください。新しい QR コードなしで自動的に再試行します。"],
        "ko": ["다른 PC 페어링","Windows PC 설정 및 연결","다른 페어링 방법","페어링이 저장되었습니다. Connect와 Tailscale을 확인하세요. 새 QR 코드 없이 자동으로 다시 시도합니다."],
        "tr": ["Başka bir bilgisayarı eşleştir","Windows bilgisayarı kur ve bağla","Diğer eşleştirme yöntemleri","Eşleştirme kaydedildi. Connect ve Tailscale’i kontrol edin. Yeni bir QR kodu olmadan otomatik olarak tekrar denenecek."],
        "vi": ["Ghép nối PC khác","Thiết lập và kết nối PC Windows","Cách ghép nối khác","Đã lưu ghép nối. Hãy kiểm tra Connect và Tailscale. Ứng dụng sẽ tự thử lại mà không cần mã QR mới."],
        "id": ["Pasangkan PC lain","Siapkan dan hubungkan PC Windows","Metode penyandingan lain","Penyandingan tersimpan. Periksa Connect dan Tailscale. Koneksi akan dicoba lagi secara otomatis tanpa kode QR baru."],
        "zh-Hans": ["配对另一台电脑","设置并连接 Windows 电脑","其他配对方式","配对已保存。请检查 Connect 和 Tailscale。系统会自动重试，无需新的二维码。"],
    ]
    private var setupLabels: [String] {
        Self.setupCopy[language.identifier] ?? Self.setupCopy["en"]!
    }

    private var connectionStatus: String {
        if device.busy { return copy(.connecting) }
        if device.paused && device.canToggle { return sessionLabels.paused }
        switch device.status {
        case .idle: return copy(device.credential == nil ? .unpaired : .connecting)
        case .paired: return copy(.connecting)
        case .received: return copy(.received)
        case .unavailable: return copy(.unavailable)
        case .timedOut: return copy(.timedOut)
        case .keyRejected: return copy(.keyRejected)
        case .keyRemovalFailed: return copy(.keyRemovalFailed)
        case .pairFailed: return copy(.pairFailed)
        case .disconnected: return copy(.disconnected)
        }
    }

    private func providerState(_ value: NativeLocalLiveReport.ProviderState) -> String {
        switch value {
        case .unknown: return copy(.unknown)
        case .present: return copy(.present)
        case .absent: return copy(.absent)
        case .limited: return copy(.limited)
        case .available: return copy(.available)
        case .busy: return copy(.occupied)
        }
    }

    private func metricTitle(_ key: String) -> String {
        switch key {
        case "cpu_percent": return "CPU"
        case "ram_percent": return "RAM"
        case "gpu_percent": return "GPU"
        case "gpu_temperature_c": return copy(.temperature)
        case "vram_percent": return "VRAM"
        default: return copy(.storage)
        }
    }
    @Environment(\.scenePhase) private var phase
    var body: some View {
        VEKAIDSignatureList {
            VEKAIDSection(copy(.privateConnection),
                          intro: VEKAIDScreenIntro(kicker: "VEKAID / Live",
                                                   summary: NativeOnboarding.title(.computer, locale: language.identifier))) {
                NativeUXPanel(title: copy(.privateConnection),
                              icon: device.credential == nil ? "desktopcomputer" : "antenna.radiowaves.left.and.right",
                              emphasized: true) {
                    HStack(spacing: 10) {
                        if device.busy { ProgressView().accessibilityHidden(true) }
                        else {
                            Image(systemName: device.reading == nil ? "circle" : "antenna.radiowaves.left.and.right")
                                .foregroundStyle(VEKAIDTheme.accessibleAccent).accessibilityHidden(true)
                        }
                        Text(connectionStatus).font(.title2.weight(.semibold))
                            .accessibilityIdentifier("native-live-status")
                    }
                    Text(copy(.readOnly)).font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                }
                if let c = device.credential {
                    Text(c.host.host ?? "").font(.caption).privacySensitive()
                    if device.canToggle {
                        Button {
                            device.togglePolling()
                        } label: {
                            Label(device.paused ? sessionLabels.resume : sessionLabels.pause,
                                  systemImage: device.paused ? "play.circle" : "pause.circle")
                        }
                        .disabled(device.busy)
                        .accessibilityIdentifier("native-live-toggle")
                        if !device.paused {
                            if device.status == .unavailable || device.status == .timedOut {
                                Text(setupLabels[3])
                                    .font(.footnote).foregroundStyle(.secondary)
                                if let deadline = pollDeadline, deadline > Date(), device.shouldPoll, !device.busy {
                                    LabeledContent(Self.nextRetry[language.identifier] ?? Self.nextRetry["en"]!) {
                                        Text(deadline, style: .timer).monospacedDigit()
                                    }.font(.footnote)
                                }
                            }
                            Button(copy(.refresh)) { device.manualRefresh() }.disabled(!device.canRefresh)
                        }
                    }
                    Button(copy(.disconnect), role: .destructive) { clearPendingInvitation(); device.disconnect(); showReplacement = false }.disabled(device.busy)
                    Button(showReplacement ? NativeReleaseCopy.text(.close, language: language) : setupLabels[0]) { clearPendingInvitation(); showReplacement.toggle() }.disabled(device.busy)
                }
                if device.credential == nil || showReplacement {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(language.identifier == "fr" ? "Connecter ton PC, étape par étape" : "Connect your PC step by step").font(.headline)
                        Text(language.identifier == "fr" ? "Affiche l’activité réelle de ton propre ordinateur : processeur, mémoire et espace disque. VEKAID ne peut pas piloter le PC." : "View real activity from your own computer: CPU, memory and storage. VEKAID cannot control the PC.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        NavigationLink {
                            NativeWindowsConnectionGuide(language: language, onInvitation: { value in
                                guard phase == .active, !device.busy else { return }
                                photo = nil
                                invitation = value
                                qrStatus = true
                            })
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "desktopcomputer")
                                    .font(.title2).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(setupLabels[1])
                                        .font(.headline).fixedSize(horizontal: false, vertical: true)
                                    Text(language.identifier == "fr" ? "Téléchargement, connexion et QR en trois étapes." : "Download, connect and scan in three steps.")
                                        .font(.subheadline).fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .foregroundStyle(VEKAIDTheme.ink)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("native-live-setup-guide")
                        Text(language.identifier == "fr" ? "Déjà connecté au réseau privé ? Génère un QR sur le PC, scanne-le puis touche Associer cet appareil." : "Already on the private network? Generate a QR on the PC, scan it, then tap Pair this device.")
                            .font(.footnote).foregroundStyle(.secondary)
                        Text(NativeCodeRuleBook.text("Ne partage jamais le QR ou le lien privé. Les statistiques restent indisponibles jusqu’à la réception de données réelles.", "Never share the QR or private link. Statistics stay unavailable until real data is received.", locale: language.identifier))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .accessibilityIdentifier("native-live-connection-help")
                }
                if device.credential == nil || showReplacement {
                    Button { clearPendingInvitation(); showCameraScanner = true } label: {
                        NativeEditorialFeature(title: copy(.scanCamera), asset: "ApprovedServers",
                                               icon: "qrcode.viewfinder", height: 108)
                    }
                    .buttonStyle(NativeEditorialPressStyle())
                    .disabled(device.busy || photo != nil)
                    .accessibilityIdentifier("native-live-camera")
                    if let qrStatus {
                        Text(qrStatus ? copy(.found) : copy(.invalidQR))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    if let target = try? DeviceInvitation(invitation), let host = target.host.host {
                        Label(host, systemImage: "desktopcomputer")
                            .font(.subheadline.weight(.medium)).privacySensitive()
                            .accessibilityIdentifier("native-live-confirm-host")
                    }
                    Button(copy(.pair)) {
                        let value = invitation
                        invitation = ""
                        qrStatus = nil
                        device.submit(value)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(NativeInvitationCandidate.accepted(invitation) == nil || device.busy || photo != nil)
                    .accessibilityIdentifier("native-live-pair")
                    DisclosureGroup(setupLabels[2], isExpanded: $showManualPairing) {
                        SecureField(copy(.invitation), text: Binding(get: { invitation }, set: { invitation = $0; qrStatus = nil }))
                            .autocorrectionDisabled().textInputAutocapitalization(.never).privacySensitive()
                            .disabled(device.busy || photo != nil)
                            .accessibilityIdentifier("native-live-invitation")
                        PhotosPicker(copy(.scanPhoto), selection: $photo, matching: .images)
                            .disabled(device.busy || photo != nil)
                            .accessibilityIdentifier("native-live-photo")
                    }
                    .accessibilityIdentifier("native-live-other-pairing")
                }
            }
            Section {
                NavigationLink { NativeLocalLiveReportView() } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(copy(.offline), systemImage: "doc.badge.clock")
                        Text(language.identifier == "fr" ? "Importer un fichier, sans connexion en direct." : "Import a file, without a live connection.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier("live-local-report")
            }
            VEKAIDSection(copy(.hardware)) {
                if device.reading == nil {
                    Label(connectionStatus, systemImage: "chart.bar.xaxis")
                        .font(.subheadline)
                        .foregroundStyle(VEKAIDTheme.muted)
                } else {
                TimelineView(.periodic(from: .now, by: 15)) { context in
                    let stale = device.reading?.isStale(at: context.date) ?? true
                    VStack(alignment: .leading, spacing: 12) {
                        if let date = device.reading?.observedAt {
                            Label(date.formatted(), systemImage: stale ? "clock.badge.exclamationmark" : "clock")
                                .font(.caption)
                            Text(stale ? copy(.stale) : (language.identifier == "fr" ? "Dernier relevé reçu du PC" : "Latest reading received from PC"))
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        NativeAnchoredFilterBar(items: [nil as String?] + NativeLocalLiveReport.metrics.map { Optional($0) },
                                                selection: $metricFocus) { key in
                            key.map { metricTitle($0) } ?? NativeUXText.all(language.identifier)
                        }
                        .accessibilityIdentifier("native-live-metric-filter")
                        ForEach(NativeLocalLiveReport.metrics.filter { metricFocus == nil || $0 == metricFocus }, id: \.self) { key in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(metricTitle(key))
                                    Spacer()
                                    if let value = device.reading?.hardware[key] {
                                        Text(value.formatted(.number.precision(.fractionLength(0...2))) +
                                             (key == "gpu_temperature_c" ? " °C" : " %")).monospacedDigit()
                                    } else { Text("—") }
                                }
                                if let value = device.reading?.hardware[key],
                                   key != "gpu_temperature_c", value.isFinite,
                                   (0...100).contains(value) {
                                    ProgressView(value: value, total: 100)
                                        .tint(stale ? .gray : VEKAIDTheme.progress)
                                        .animation(metricSystemMotion || metricAppMotion ? nil : .easeOut(duration: 0.24), value: value)
                                        .accessibilityHidden(true)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                }
            }
            if let reading = device.reading, !reading.providers.isEmpty {
                VEKAIDSection(copy(.providers)) {
                    Text(copy(.provenance))
                        .font(.footnote).foregroundStyle(.secondary)
                    ForEach(reading.providers, id: \.id) { row in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(row.id.title).font(.headline)
                            Text(providerState(row.state)).foregroundStyle(.secondary)
                            if let usage = row.used_percent {
                                Text(copy(.usage) + " " + usage.formatted() + " %")
                            }
                            if let reset = row.reset_at.flatMap(NativeLocalLiveReport.parseDate) {
                                Text(copy(.reset) + " " + reset.formatted())
                            }
                        }
                    }
                }
            }
        }.navigationTitle("Live Intelligence")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { onScreen = true; device.setVisible(phase == .active) }
        .onDisappear { onScreen = false; device.setVisible(false) }
        .onChange(of: phase) { next in
            device.setVisible(onScreen && next == .active)
            if next == .background { clearPendingInvitation() }
        }
        .task(id: phase == .active && device.shouldPoll) {
            guard !Task.isCancelled else { return }
            let run = UUID()
            pollSession = run
            pollDeadline = nil
            defer { if pollSession == run { pollDeadline = nil } }
            guard phase == .active, device.shouldPoll else { return }
            while !Task.isCancelled && device.shouldPoll && pollSession == run {
                pollDeadline = nil
                await device.refresh()
                guard !Task.isCancelled, device.shouldPoll, pollSession == run else { return }
                let delay = device.refreshDelay
                pollDeadline = Date().addingTimeInterval(Double(delay) / 1_000_000_000)
                do { try await Task.sleep(nanoseconds: delay) }
                catch { return }
            }
        }
        .sheet(isPresented: $showCameraScanner) {
            NativeInvitationScanner(language: language) { value in
                guard showCameraScanner, phase == .active, !device.busy,
                      device.credential == nil || showReplacement else { return }
                invitation = value
                qrStatus = true
                showCameraScanner = false
            }
        }
        .onChange(of: device.pairingRevision) { _ in
            showReplacement = false
            clearPendingInvitation()
        }
        .onChange(of: photo) { item in
            guard let item else { return }
            let ticket = UUID()
            scanRevision = ticket
            // Do not reuse a previous invitation if the newly selected photo fails to decode.
            invitation = ""
            qrStatus = nil
            Task {
                defer { if scanRevision == ticket, photo == item { photo = nil } }
                guard let data = try? await item.loadTransferable(type: Data.self), data.count <= 15_000_000 else {
                    if scanRevision == ticket, photo == item, phase != .background { qrStatus = false }
                    return
                }
                let value = await Task.detached(priority: .userInitiated) { () -> String? in
                    let request = VNDetectBarcodesRequest(); request.symbologies = [.qr]
                    guard (try? VNImageRequestHandler(data: data).perform([request])) != nil,
                          let results = request.results, results.count == 1 else { return nil }
                    return NativeInvitationCandidate.accepted(results.first?.payloadStringValue)
                }.value
                guard scanRevision == ticket, photo == item, phase != .background,
                      device.credential == nil || showReplacement else { return }
                guard let value else { qrStatus = false; return }
                invitation = value; qrStatus = true
            }
        }
    }
}

