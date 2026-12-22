import Foundation
enum NativeUpdateCenter {
    enum Key: Int, CaseIterable { case title, installed, builds, explanation, unknown }
    static let officialBuilds = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/actions")!
    static func text(_ key: Key, _ language: String) -> String {
        (labels[language] ?? labels["en"]!)[key.rawValue]
    }
    static func isComplete(_ language: String) -> Bool {
        guard let row = labels[language] else { return false }
        return row.count == Key.allCases.count && row.allSatisfy { !$0.isEmpty }
    }
    static func version(_ version: String?, _ build: String?) -> String? {
        guard let version, let build, !version.isEmpty, !build.isEmpty else { return nil }
        return "\u{2068}\(version) (\(build))\u{2069}"
    }
    private static let labels: [String: [String]] = [
        "fr": ["Mises à jour", "Version installée", "Consulter les compilations officielles", "Une nouvelle version native doit être signée et installée. Cet écran ne vérifie pas automatiquement les nouvelles versions.", "Version inconnue"],
        "en": ["Updates", "Installed version", "View official builds", "A new native version must be signed and installed. This screen does not automatically check for updates.", "Unknown version"],
        "ar": ["التحديثات", "الإصدار المثبت", "عرض الإصدارات الرسمية", "يجب توقيع الإصدار الأصلي الجديد وتثبيته. لا تتحقق هذه الشاشة من التحديثات تلقائيًا.", "إصدار غير معروف"],
        "de": ["Updates", "Installierte Version", "Offizielle Builds ansehen", "Eine neue native Version muss signiert und installiert werden. Dieser Bildschirm prüft Updates nicht automatisch.", "Unbekannte Version"],
        "es": ["Actualizaciones", "Versión instalada", "Ver compilaciones oficiales", "Una nueva versión nativa debe firmarse e instalarse. Esta pantalla no busca actualizaciones automáticamente.", "Versión desconocida"],
        "hi": ["अपडेट", "इंस्टॉल किया गया संस्करण", "आधिकारिक बिल्ड देखें", "नए नेटिव संस्करण पर हस्ताक्षर करके उसे इंस्टॉल करना होगा। यह स्क्रीन अपने आप अपडेट नहीं जाँचती।", "अज्ञात संस्करण"],
        "id": ["Pembaruan", "Versi terpasang", "Lihat build resmi", "Versi native baru harus ditandatangani dan dipasang. Layar ini tidak memeriksa pembaruan secara otomatis.", "Versi tidak diketahui"],
        "it": ["Aggiornamenti", "Versione installata", "Vedi le build ufficiali", "Una nuova versione nativa deve essere firmata e installata. Questa schermata non controlla automaticamente gli aggiornamenti.", "Versione sconosciuta"],
        "ja": ["アップデート", "インストール済みバージョン", "公式ビルドを表示", "新しいネイティブ版は署名してインストールする必要があります。この画面は更新を自動確認しません。", "不明なバージョン"],
        "ko": ["업데이트", "설치된 버전", "공식 빌드 보기", "새 네이티브 버전은 서명 후 설치해야 합니다. 이 화면은 업데이트를 자동 확인하지 않습니다.", "알 수 없는 버전"],
        "nl": ["Updates", "Geïnstalleerde versie", "Officiële builds bekijken", "Een nieuwe native versie moet worden ondertekend en geïnstalleerd. Dit scherm controleert niet automatisch op updates.", "Onbekende versie"],
        "pt": ["Atualizações", "Versão instalada", "Ver builds oficiais", "Uma nova versão nativa deve ser assinada e instalada. Esta tela não verifica atualizações automaticamente.", "Versão desconhecida"],
        "ru": ["Обновления", "Установленная версия", "Официальные сборки", "Новую нативную версию нужно подписать и установить. Этот экран не проверяет обновления автоматически.", "Неизвестная версия"],
        "tr": ["Güncellemeler", "Yüklü sürüm", "Resmî derlemeleri görüntüle", "Yeni yerel sürüm imzalanmalı ve kurulmalıdır. Bu ekran güncellemeleri otomatik olarak denetlemez.", "Bilinmeyen sürüm"],
        "vi": ["Cập nhật", "Phiên bản đã cài đặt", "Xem bản dựng chính thức", "Phiên bản native mới cần được ký và cài đặt. Màn hình này không tự động kiểm tra cập nhật.", "Phiên bản không xác định"],
        "zh-Hans": ["更新", "已安装版本", "查看官方构建", "新的原生版本需要签名并安装。此页面不会自动检查更新。", "未知版本"]
    ]
}
#if canImport(SwiftUI)
import SwiftUI
struct NativeUpdateCenterView: View {
    let language: NativeShellLocale
    private func tr(_ key: NativeUpdateCenter.Key) -> String { NativeUpdateCenter.text(key, language.identifier) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VEKAIDPanel {
                    VStack(alignment: .leading, spacing: 16) {
                        VEKAIDMark()
                            .stroke(VEKAIDMark.silver, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                            .frame(width: 56, height: 56)
                            .accessibilityHidden(true)
                        Text(tr(.installed)).font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
                        Text(NativeUpdateCenter.version(
                            Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
                            Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
                        ) ?? tr(.unknown))
                        .font(.largeTitle.weight(.semibold).monospacedDigit())
                        .accessibilityIdentifier("native-update-installed")
                    }
                }
                Link(destination: NativeUpdateCenter.officialBuilds) {
                    Label(tr(.builds), systemImage: "arrow.up.right.square")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(VEKAIDTheme.paper))
                        .foregroundStyle(VEKAIDTheme.onPaper)
                }
                .accessibilityIdentifier("native-update-builds")
                Text(tr(.explanation)).font(.subheadline).foregroundStyle(VEKAIDTheme.muted)
            }
            .padding(VEKAIDTheme.pageInset)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background { VEKAIDAtmosphere() }
        .navigationTitle(tr(.title))
    }
}
#endif
