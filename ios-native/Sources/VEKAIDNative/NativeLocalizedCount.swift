import Foundation

enum NativeLocalizedCount {
    /// Localizes a generated numeric count and gives the caller exactly one isolating pair.
    /// Only platform-generated numeric labels pass through here, never user strings.
    static func isolated(_ value: Int, locale: Locale) -> String {
        let formatted = value.formatted(.number.locale(locale))
        let clean = formatted.unicodeScalars.filter { !(0x2066...0x2069).contains($0.value) }
        return "\u{2068}" + String(String.UnicodeScalarView(clean)) + "\u{2069}"
    }
}
