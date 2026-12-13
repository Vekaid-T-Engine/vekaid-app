import Foundation
import XCTest
@testable import VEKAIDNative

/// Graphite × Liquid Silver × Subtle Titanium Blue (13 December 2026): the palette is official,
/// readable on graphite, and written in one place only.
final class VEKAIDColorTokenTests: XCTestCase {
    typealias P = VEKAIDTheme.Palette

    func testOfficialPaletteValues() {
        XCTAssertEqual(P.graphite, .init(0x0B0D10))
        XCTAssertEqual(P.surface, .init(0x12161B))
        XCTAssertEqual(P.silver, .init(0xAEB7C2))
        XCTAssertEqual(P.softWhite, .init(0xF3F5F7))
        XCTAssertEqual(P.titanium, .init(0x7298C9))
        XCTAssertEqual(P.titaniumBright, .init(0xB7D2F2))
        XCTAssertEqual(P.titaniumDeep, .init(0x405D82))
        XCTAssertEqual(P.titaniumInteractive, .init(0x4E7BFF))
    }

    /// WCAG 2.2: 4.5:1 for text, 3:1 for controls; body text keeps the 7:1 of the previous grey.
    func testTextAndAccentsAreReadableOnEverySurface() {
        for background in [P.graphite, P.surface, P.surfaceRaised] {
            XCTAssertGreaterThanOrEqual(P.softWhite.contrast(with: background), 7, "ink")
            XCTAssertGreaterThanOrEqual(P.mutedText.contrast(with: background), 7, "muted text")
            XCTAssertGreaterThanOrEqual(P.titanium.contrast(with: background), 4.5, "tint, links, progress")
            XCTAssertGreaterThanOrEqual(P.titaniumBright.contrast(with: background), 7, "accessible accent")
            XCTAssertGreaterThanOrEqual(P.silver.contrast(with: background), 4.5, "metallic text")
        }
        XCTAssertGreaterThanOrEqual(P.softWhite.contrast(with: P.titaniumDeep), 4.5, "light text on the selected segment")
        XCTAssertGreaterThanOrEqual(P.graphite.contrast(with: P.selectedSurface), 7, "dock icon on the active capsule")
        XCTAssertGreaterThanOrEqual(P.graphite.contrast(with: P.softWhite), 7, "primary button")
    }

    /// Dark-mode elevation (owner lesson, 13 December 2026): each level is lighter than the one
    /// below, by a step large enough to read, and the four values are the validated ones.
    func testSurfacesGetLighterWithElevation() {
        typealias E = VEKAIDTheme.Elevation
        XCTAssertEqual(E.allCases.map(\.rgb), [.init(0x0B0D10), .init(0x12161B), .init(0x1A1F26), .init(0x252C35)])
        for (lower, upper) in zip(E.allCases, E.allCases.dropFirst()) {
            XCTAssertGreaterThan(upper.rgb.luminance, lower.rgb.luminance, "\(upper) must be lighter than \(lower)")
            XCTAssertGreaterThanOrEqual(upper.rgb.contrast(with: lower.rgb), 1.05, "\(upper) must stand out from \(lower)")
        }
        // Depth, not a new colour: every level keeps a slight blue cast and stays a dark neutral.
        for level in E.allCases {
            XCTAssertGreaterThanOrEqual(level.rgb.blue, level.rgb.red)
            XCTAssertLessThan(level.rgb.luminance, 0.05)
        }
    }

    /// Text, secondary text and the titanium accent stay readable at every elevation (WCAG 2.2).
    func testTextAndAccentStayReadableAtEveryElevation() {
        for level in VEKAIDTheme.Elevation.allCases {
            XCTAssertGreaterThanOrEqual(P.softWhite.contrast(with: level.rgb), 7, "ink on \(level)")
            XCTAssertGreaterThanOrEqual(P.mutedText.contrast(with: level.rgb), 7, "muted on \(level)")
            XCTAssertGreaterThanOrEqual(P.titanium.contrast(with: level.rgb), 4.5, "titanium on \(level)")
            XCTAssertGreaterThanOrEqual(P.titaniumBright.contrast(with: level.rgb), 7, "bright titanium on \(level)")
        }
    }

    /// Accents stay desaturated: no neon. Saturation (HSV) of every accent but the reserved
    /// interactive one stays under 55 % (the official deep titanium is at 51 %).
    func testAccentsAreDesaturatedTitanium() {
        func saturation(_ c: VEKAIDTheme.RGB) -> Double {
            let high = Double(max(c.red, c.green, c.blue)), low = Double(min(c.red, c.green, c.blue))
            return high == 0 ? 0 : (high - low) / high
        }
        for accent in [P.titanium, P.titaniumBright, P.titaniumDeep, P.selectedSurface] {
            XCTAssertLessThan(saturation(accent), 0.55)
            XCTAssertGreaterThan(accent.blue, accent.red, "a blue cast, not a grey")
        }
    }

    /// Colour values are written only in VEKAIDDesign.swift: screens use the semantic roles.
    func testNoScreenWritesARawColourValue() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/VEKAIDNative", isDirectory: true)
        let files = try FileManager.default.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" && $0.lastPathComponent != "VEKAIDDesign.swift" }
        XCTAssertGreaterThan(files.count, 100, "The scan must see the whole module")
        let raw = try NSRegularExpression(pattern: #"(UI)?Color\(\s*red:|\bColor\(\s*hex|#colorLiteral|\b0x[0-9A-Fa-f]{6}\b"#)
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            let hits = raw.numberOfMatches(in: text, range: NSRange(text.startIndex..., in: text))
            XCTAssertEqual(hits, 0, "Raw colour value in \(file.lastPathComponent): use a VEKAIDTheme role")
        }
    }
}
