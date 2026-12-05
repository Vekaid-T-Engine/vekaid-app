import Foundation

enum NativeReadingMode {
    static let preferenceKey = "vekaid.native.simplifiedReading.v1"

    // Mirrors the Web setting; article text, source, speech and Dynamic Type stay intact.
    static func lineSpacing(_ enabled: Bool) -> CGFloat { enabled ? 6 : 0 }

    private static let labels: [String: String] = [
        "fr": "Lecture simplifiée", "en": "Simplified reading",
        "de": "Vereinfachtes Lesen", "zh-Hans": "简化阅读",
        "es": "Lectura simplificada", "it": "Lettura semplificata",
        "pt": "Leitura simplificada", "ja": "読みやすい表示",
        "ko": "간편 읽기", "ar": "قراءة مبسطة",
        "ru": "Упрощённое чтение", "hi": "सरल पठन",
        "tr": "Basitleştirilmiş okuma", "vi": "Đọc đơn giản",
        "nl": "Vereenvoudigd lezen", "id": "Bacaan sederhana"
    ]

    static func label(_ locale: String) -> String { labels[locale] ?? labels["fr"]! }
}
