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

    /// Immersive recovery: a graphite action surface with bright ink, bounded by titanium.
    /// The accent remains visible against both the control and the adjacent surface.
    func testNeutralPrimaryActionHasReadableTextAndSeparation() {
        XCTAssertGreaterThanOrEqual(P.softWhite.contrast(with: P.floating), 7)
        for surface in VEKAIDTheme.Elevation.allCases {
            XCTAssertGreaterThanOrEqual(P.titaniumBright.contrast(with: surface.rgb), 3)
        }
        XCTAssertGreaterThanOrEqual(P.graphite.contrast(with: P.softWhite), 7)
    }

    /// Dark-mode elevation (owner lesson, 13 December 2026): the four owner-validated values, and
    /// each level lighter than the one below (monotonic luminance). No minimum step between levels
    /// is asserted: no standard defines one (WCAG 1.4.11 concerns component boundaries), so the
    /// visible separation is checked on the real screenshots instead (DESIGN-TITANIUM-BLUE.md).
    func testSurfacesGetLighterWithElevation() {
        typealias E = VEKAIDTheme.Elevation
        XCTAssertEqual(E.allCases.map(\.rgb), [.init(0x0B0D10), .init(0x12161B), .init(0x1A1F26), .init(0x252C35)])
        for (lower, upper) in zip(E.allCases, E.allCases.dropFirst()) {
            XCTAssertGreaterThan(upper.rgb.luminance, lower.rgb.luminance, "\(upper) must be lighter than \(lower)")
        }
    }

    /// Text, secondary text and the titanium accent stay readable at every elevation. Thresholds:
    /// WCAG 2.2 1.4.6 (AAA, 7:1) for text, VEKAID's internal target; 1.4.3 (AA, 4.5:1) for the
    /// titanium accent, which also labels links and controls.
    func testTextAndAccentStayReadableAtEveryElevation() {
        for level in VEKAIDTheme.Elevation.allCases {
            XCTAssertGreaterThanOrEqual(P.softWhite.contrast(with: level.rgb), 7, "ink on \(level)")
            XCTAssertGreaterThanOrEqual(P.mutedText.contrast(with: level.rgb), 7, "muted on \(level)")
            XCTAssertGreaterThanOrEqual(P.titanium.contrast(with: level.rgb), 4.5, "titanium on \(level)")
            XCTAssertGreaterThanOrEqual(P.titaniumBright.contrast(with: level.rgb), 7, "bright titanium on \(level)")
        }
    }

    // The accents are the owner's exact values (testOfficialPaletteValues). No saturation ceiling
    // is asserted: none is normative, and "desaturated" is judged on the screenshots.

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
