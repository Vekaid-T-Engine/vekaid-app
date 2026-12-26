import Foundation
import XCTest
@testable import VEKAIDNative

/// Graphite × Liquid Silver × Subtle Titanium Blue (13 December 2026): the palette is official,
/// readable on graphite, and written in one place only.
final class VEKAIDColorTokenTests: XCTestCase {
    typealias P = VEKAIDTheme.Palette

    func testOfficialPaletteValues() {
        XCTAssertEqual(P.graphite, .init(0x08090B))
        XCTAssertEqual(P.surface, .init(0x171A1F))
        XCTAssertEqual(P.silver, .init(0xA9AFB7))
        XCTAssertEqual(P.softWhite, .init(0xEDEFF2))
        XCTAssertEqual(P.titanium, .init(0xA9AFB7))
        XCTAssertEqual(P.titaniumBright, .init(0xEDEFF2))
        XCTAssertEqual(P.titaniumDeep, .init(0x353F4B))
        XCTAssertEqual(P.titaniumInteractive, .init(0xD1D5DA))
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
        XCTAssertEqual(E.allCases.map(\.rgb), [.init(0x08090B), .init(0x171A1F), .init(0x20242A), .init(0x292D33)])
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

    /// Paper contexts (Academy) have a separate, centrally defined palette.
    func testPaperTextAndFeedbackContrast() {
        typealias L = VEKAIDTheme.PaperPalette
        for background in [L.canvas, L.surface, L.surfaceRaised, L.floating] {
            XCTAssertGreaterThanOrEqual(L.ink.contrast(with: background), 7)
            for foreground in [L.muted, L.accent, L.correct, L.incorrect] {
                XCTAssertGreaterThanOrEqual(foreground.contrast(with: background), 4.5)
            }
        }
        XCTAssertGreaterThanOrEqual(L.ink.contrast(with: L.surfaceRaised), 7, "primary action")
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
