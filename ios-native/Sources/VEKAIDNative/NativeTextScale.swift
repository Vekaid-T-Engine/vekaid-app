/// Independent of SwiftUI so the accessibility floor can be exercised on Linux too.
enum NativeTextScale: String, CaseIterable {
    case system, larger, largest

    static let preferenceKey = "vekaid.native.textScale.v1"

    enum Label: Int, CaseIterable { case title, system, larger, largest, floorHint, contrast }

    func resolved<T: Comparable>(system: T, larger: T, largest: T) -> T {
        switch self {
        case .system: return system
        case .larger: return max(system, larger)
        case .largest: return max(system, largest)
        }
    }

    var label: Label {
        switch self {
        case .system: return .system
        case .larger: return .larger
        case .largest: return .largest
        }
    }

    static func text(_ label: Label, locale: String) -> String {
        let row = labels[locale] ?? labels["en"]!
        return row[label.rawValue]
    }

    static func complete(_ locale: String) -> Bool {
        guard let row = labels[locale], row.count == Label.allCases.count else { return false }
        return row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": ["Taille du texte", "Réglage iOS", "Grand", "Très grand", "VEKAID peut agrandir le texte, mais ne réduit jamais la taille choisie dans iOS.", "Contraste renforcé"],
        "en": ["Text size", "iOS setting", "Large", "Extra large", "VEKAID can enlarge text but never makes it smaller than your iOS setting.", "Increase contrast"],
        "ar": ["حجم النص", "إعداد iOS", "كبير", "كبير جدًا", "يمكن لـ VEKAID تكبير النص، لكنه لا يصغّره أبدًا عن الحجم المحدد في iOS.", "زيادة التباين"],
        "de": ["Textgröße", "iOS-Einstellung", "Groß", "Sehr groß", "VEKAID kann Text vergrößern, macht ihn aber nie kleiner als in iOS eingestellt.", "Kontrast erhöhen"],
        "es": ["Tamaño del texto", "Ajuste de iOS", "Grande", "Muy grande", "VEKAID puede ampliar el texto, pero nunca lo reduce por debajo del ajuste de iOS.", "Aumentar el contraste"],
        "hi": ["टेक्स्ट का आकार", "iOS सेटिंग", "बड़ा", "बहुत बड़ा", "VEKAID टेक्स्ट बड़ा कर सकता है, लेकिन उसे iOS में चुने गए आकार से छोटा नहीं करता।", "कॉन्ट्रास्ट बढ़ाएँ"],
        "id": ["Ukuran teks", "Pengaturan iOS", "Besar", "Sangat besar", "VEKAID dapat memperbesar teks, tetapi tidak akan membuatnya lebih kecil dari pengaturan iOS.", "Tingkatkan kontras"],
        "it": ["Dimensione del testo", "Impostazione iOS", "Grande", "Molto grande", "VEKAID può ingrandire il testo, ma non lo rende mai più piccolo della dimensione impostata in iOS.", "Aumenta il contrasto"],
        "ja": ["文字サイズ", "iOSの設定", "大きい", "とても大きい", "VEKAIDで文字を大きくできます。iOSで選んだサイズより小さくなることはありません。", "コントラストを上げる"],
        "ko": ["텍스트 크기", "iOS 설정", "크게", "매우 크게", "VEKAID에서 텍스트를 확대할 수 있지만 iOS에서 선택한 크기보다 작아지지는 않습니다.", "대비 증가"],
        "nl": ["Tekstgrootte", "iOS-instelling", "Groot", "Extra groot", "VEKAID kan tekst vergroten, maar maakt die nooit kleiner dan ingesteld in iOS.", "Verhoog contrast"],
        "pt": ["Tamanho do texto", "Definição do iOS", "Grande", "Muito grande", "O VEKAID pode aumentar o texto, mas nunca o torna menor do que o tamanho escolhido no iOS.", "Aumentar contraste"],
        "ru": ["Размер текста", "Настройка iOS", "Крупный", "Очень крупный", "VEKAID может увеличить текст, но никогда не делает его меньше, чем задано в iOS.", "Повысить контрастность"],
        "tr": ["Metin boyutu", "iOS ayarı", "Büyük", "Çok büyük", "VEKAID metni büyütebilir ancak iOS’ta seçilen boyuttan daha küçük yapmaz.", "Kontrastı artır"],
        "vi": ["Cỡ chữ", "Cài đặt iOS", "Lớn", "Rất lớn", "VEKAID có thể tăng cỡ chữ nhưng không bao giờ giảm xuống dưới cỡ đã chọn trong iOS.", "Tăng độ tương phản"],
        "zh-Hans": ["文字大小", "跟随 iOS", "大", "特大", "VEKAID 可以放大文字，但不会小于你在 iOS 中选择的字号。", "增强对比度"]
    ]
}
