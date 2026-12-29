#if os(iOS)
import SwiftUI
import LocalAuthentication
import UIKit

private enum DeviceLockCopy {
    static let key = "vekaid.native.deviceLock.v1"
    static func row(_ language: String) -> [String] {
        switch language {
        case "fr": return ["Verrouiller VEKAID sur cet appareil", "Déverrouiller VEKAID", "Utilise Face ID, Touch ID ou le code de l’appareil.", "Authentification impossible. Vérifie le code de l’appareil et réessaie."]
        case "de": return ["VEKAID auf diesem Gerät sperren", "VEKAID entsperren", "Mit Face ID, Touch ID oder Gerätecode.", "Authentifizierung fehlgeschlagen. Prüfe den Gerätecode und versuche es erneut."]
        case "es": return ["Bloquear VEKAID en este dispositivo", "Desbloquear VEKAID", "Usa Face ID, Touch ID o el código del dispositivo.", "No se pudo verificar. Comprueba el código e inténtalo de nuevo."]
        case "it": return ["Blocca VEKAID sul dispositivo", "Sblocca VEKAID", "Usa Face ID, Touch ID o il codice del dispositivo.", "Verifica non riuscita. Controlla il codice e riprova."]
        case "pt": return ["Bloquear VEKAID neste aparelho", "Desbloquear VEKAID", "Use Face ID, Touch ID ou o código do aparelho.", "Falha na autenticação. Verifique o código e tente novamente."]
        case "nl": return ["Vergrendel VEKAID op dit apparaat", "Ontgrendel VEKAID", "Gebruik Face ID, Touch ID of de toegangscode.", "Verificatie mislukt. Controleer de code en probeer opnieuw."]
        case "ar": return ["قفل VEKAID على هذا الجهاز", "فتح VEKAID", "استخدم Face ID أو Touch ID أو رمز دخول الجهاز.", "تعذّر التحقق. راجع رمز دخول الجهاز وحاول مرة أخرى."]
        case "zh-Hans": return ["在此设备上锁定 VEKAID", "解锁 VEKAID", "使用面容 ID、触控 ID 或设备密码。", "验证失败。请检查设备密码并重试。"]
        case "ja": return ["このデバイスで VEKAID をロック", "VEKAID のロックを解除", "Face ID、Touch ID またはパスコードを使用します。", "認証できません。パスコードを確認して再試行してください。"]
        case "ko": return ["이 기기에서 VEKAID 잠그기", "VEKAID 잠금 해제", "Face ID, Touch ID 또는 기기 암호를 사용하세요.", "인증할 수 없습니다. 암호를 확인하고 다시 시도하세요."]
        case "ru": return ["Блокировать VEKAID на этом устройстве", "Разблокировать VEKAID", "Используйте Face ID, Touch ID или код устройства.", "Проверьте код устройства и повторите попытку."]
        case "tr": return ["Bu cihazda VEKAID’i kilitle", "VEKAID kilidini aç", "Face ID, Touch ID veya cihaz parolasını kullan.", "Doğrulama başarısız. Parolayı kontrol edip tekrar dene."]
        case "hi": return ["इस डिवाइस पर VEKAID लॉक करें", "VEKAID अनलॉक करें", "Face ID, Touch ID या डिवाइस पासकोड का उपयोग करें।", "सत्यापन विफल। पासकोड जाँचकर फिर कोशिश करें।"]
        case "vi": return ["Khóa VEKAID trên thiết bị này", "Mở khóa VEKAID", "Dùng Face ID, Touch ID hoặc mật mã thiết bị.", "Không thể xác thực. Kiểm tra mật mã rồi thử lại."]
        case "id": return ["Kunci VEKAID di perangkat ini", "Buka kunci VEKAID", "Gunakan Face ID, Touch ID, atau kode perangkat.", "Verifikasi gagal. Periksa kode perangkat dan coba lagi."]
        default: return ["Lock VEKAID on this device", "Unlock VEKAID", "Use Face ID, Touch ID or the device passcode.", "Authentication failed. Check your device passcode and try again."]
        }
    }
}

/// No biometric data leaves the system. Require device authentication for either preference change.
struct NativeDeviceLockSetting: View {
    let language: NativeShellLocale
    @AppStorage(DeviceLockCopy.key) private var enabled = false
    @State private var verifying = false
    @State private var failed = false

    var body: some View {
        let copy = DeviceLockCopy.row(language.identifier)
        VStack(alignment: .leading, spacing: 8) {
            Toggle(copy[0], isOn: Binding(get: { enabled }, set: { requested in
                guard !verifying else { return }
                verifying = true
                Task { @MainActor in
                    defer { verifying = false }
                    let ok = try? await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: copy[0])
                    failed = ok != true
                    if ok == true { enabled = requested }
                }
            })).disabled(verifying)
                .accessibilityIdentifier("native-device-lock-toggle")
            Text(failed ? copy[3] : copy[2]).font(.footnote).foregroundStyle(.secondary)
            if enabled {
                Text(language.identifier == "fr" ? "Verrouillage VEKAID actif. Pour le désactiver, utilise ce bouton après déverrouillage. Le réglage Face ID de l’iPhone est indépendant." : "VEKAID lock is active. To turn it off, use this switch after unlocking. The iPhone Face ID setting is separate.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

/// A scene-local window also covers presented sheets without discarding in-progress editors.
struct NativeDeviceLock: UIViewRepresentable {
    let language: NativeShellLocale
    @Environment(\.scenePhase) private var phase
    @AppStorage(DeviceLockCopy.key) private var enabled = false

    func makeUIView(context: Context) -> Shield { Shield() }
    func updateUIView(_ view: Shield, context: Context) {
        view.update(enabled: enabled, phase: phase, language: language.identifier)
    }
    static func dismantleUIView(_ view: Shield, coordinator: ()) { view.dismiss() }

    final class Shield: UIView {
        private var lockWindow: UIWindow?
        private var authentication: LAContext?
        private var initialized = false
        private var locked = false
        private var locale = "en"

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil && locked { present() }
        }

        func update(enabled: Bool, phase: ScenePhase, language: String) {
            locale = language
            if !enabled {
                dismiss()
            } else if !initialized || phase == .background {
                authentication?.invalidate()
                authentication = nil
                locked = true
                present()
            }
            initialized = true
        }

        private func present(failed: Bool = false) {
            guard let scene = window?.windowScene else { return }
            let shield = lockWindow ?? UIWindow(windowScene: scene)
            let copy = DeviceLockCopy.row(locale)
            shield.windowLevel = .alert + 1
            shield.rootViewController = UIHostingController(rootView:
                VStack(spacing: 18) {
                    Image(systemName: "lock.fill").font(.largeTitle)
                    Text("VEKAID").font(.title.bold())
                    Text(failed ? copy[3] : copy[2]).multilineTextAlignment(.center)
                    Button(copy[1]) { [weak self] in self?.unlock() }
                        .buttonStyle(.borderedProminent).tint(Color(white: 0.82)).foregroundStyle(.black).controlSize(.large)
                }
                .padding().frame(maxWidth: .infinity, maxHeight: .infinity)
                .foregroundStyle(.white).background(Color.black.ignoresSafeArea())
                .environment(\.layoutDirection, locale == "ar" ? .rightToLeft : .leftToRight))
            lockWindow = shield
            shield.makeKeyAndVisible()
        }

        private func unlock() {
            guard authentication == nil, locked else { return }
            let context = LAContext()
            authentication = context
            Task { @MainActor [weak self] in
                let ok = try? await context.evaluatePolicy(.deviceOwnerAuthentication,
                    localizedReason: DeviceLockCopy.row(self?.locale ?? "en")[1])
                guard let self, self.authentication === context else { return }
                self.authentication = nil
                if ok == true { self.dismiss() } else { self.present(failed: true) }
            }
        }

        func dismiss() {
            locked = false
            authentication?.invalidate()
            authentication = nil
            if let lockWindow {
                lockWindow.isHidden = true
                self.lockWindow = nil
                window?.makeKey()
            }
        }
    }
}
#endif
