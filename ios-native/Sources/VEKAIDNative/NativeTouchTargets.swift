import Foundation

enum NativeTouchTargets {
    static let preferenceKey = "vekaid.native.largerTouchTargets.v1"

    static func minimum(_ current: CGFloat, enlarged: Bool) -> CGFloat {
        enlarged ? max(current, 56) : current
    }

    static func title(_ locale: String) -> String { copy(locale).title }
    static func resetTitle(_ locale: String) -> String { copy(locale).reset }
    static func hasCopy(_ locale: String) -> Bool { labels[locale] != nil }

    private static func copy(_ locale: String) -> (title: String, reset: String) {
        labels[locale] ?? labels["en"]!
    }

    // Labels from the pinned Web accessibility.js; reset affects only in-app preferences.
    private static let labels: [String: (title: String, reset: String)] = [
        "fr": ("Zones tactiles élargies", "Réinitialiser"),
        "en": ("Larger touch targets", "Reset"),
        "de": ("Größere Touchflächen", "Zurücksetzen"),
        "zh-Hans": ("扩大触控区域", "重置"),
        "es": ("Áreas táctiles más grandes", "Restablecer"),
        "it": ("Aree tattili più grandi", "Ripristina"),
        "pt": ("Áreas de toque maiores", "Repor"),
        "ja": ("タッチ領域を拡大", "リセット"),
        "ko": ("터치 영역 확대", "초기화"),
        "ar": ("تكبير مناطق اللمس", "إعادة ضبط"),
        "ru": ("Увеличить области касания", "Сбросить"),
        "hi": ("बड़े स्पर्श क्षेत्र", "रीसेट"),
        "tr": ("Daha büyük dokunma alanları", "Sıfırla"),
        "vi": ("Vùng chạm lớn hơn", "Đặt lại"),
        "nl": ("Grotere aanraakgebieden", "Herstellen"),
        "id": ("Area sentuh lebih besar", "Atur ulang"),
    ]
}
