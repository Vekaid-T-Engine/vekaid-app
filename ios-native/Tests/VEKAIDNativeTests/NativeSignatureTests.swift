import SwiftUI
import XCTest
@testable import VEKAIDNative

final class NativeSignatureTests: XCTestCase {
    func testDotWaveStaysInsideItsBoundsAndIsNeverEmpty() {
        for time in [0.0, 1.7, 42.0, 3599.0] {
            let dots = VEKAIDDotWave.dots(columns: 44, rows: 22, time: time)
            XCTAssertGreaterThan(dots.count, 100, "time \(time)")
            XCTAssertLessThanOrEqual(dots.count, 44 * 22)
            for dot in dots {
                XCTAssertTrue((0...1).contains(dot.x) && (0...1).contains(dot.y))
                XCTAssertTrue(dot.opacity > 0.02 && dot.opacity <= 0.8)
                XCTAssertTrue(dot.radius == 0.7 || dot.radius == 1.2)
            }
        }
    }

    func testDotWaveRisesToTheRightAndBrightensLikeTheWebHero() {
        let dots = VEKAIDDotWave.dots(columns: 44, rows: 22, time: 0)
        let left = dots.filter { $0.x < 0.25 }
        let right = dots.filter { $0.x > 0.75 }
        func mean(_ values: [Double]) -> Double { values.reduce(0, +) / Double(max(1, values.count)) }
        XCTAssertGreaterThan(mean(left.map(\.y)), mean(right.map(\.y)), "band climbs from bottom-left to top-right")
        XCTAssertGreaterThan(mean(right.map(\.opacity)), mean(left.map(\.opacity)))
    }

    func testDotWaveIsDeterministicAndActuallyMoves() {
        XCTAssertEqual(VEKAIDDotWave.dots(columns: 30, rows: 12, time: 5),
                       VEKAIDDotWave.dots(columns: 30, rows: 12, time: 5))
        XCTAssertNotEqual(VEKAIDDotWave.dots(columns: 30, rows: 12, time: 5),
                          VEKAIDDotWave.dots(columns: 30, rows: 12, time: 6))
        XCTAssertTrue(VEKAIDDotWave.dots(columns: 1, rows: 12, time: 0).isEmpty)
    }

    func testOrbitPhaseWrapsAndArcStaysOnTheRing() {
        XCTAssertEqual(VEKAIDOrbitMotion.phase(at: 0), 0, accuracy: 1e-9)
        XCTAssertEqual(VEKAIDOrbitMotion.phase(at: VEKAIDOrbitMotion.period * 3.5), 0.5, accuracy: 1e-9)
        XCTAssertEqual(VEKAIDOrbitMotion.phase(at: -VEKAIDOrbitMotion.period / 4), 0.75, accuracy: 1e-9)
        XCTAssertEqual(VEKAIDOrbitMotion.arcStart(-2), 90)
        XCTAssertEqual(VEKAIDOrbitMotion.arcStart(9), 450)
        XCTAssertTrue((0.1...0.5).contains(VEKAIDOrbitMotion.arcLength))
    }

    func testDockReservesMoreSpaceThanItOccupies() {
        XCTAssertGreaterThan(VEKAIDSignature.dockReservedSpace,
                             VEKAIDSignature.dockHeight + VEKAIDSignature.dockBottomGap)
        XCTAssertGreaterThanOrEqual(VEKAIDSignature.dockHeight, 48 + 10, "dock buttons keep a 48 pt target")
    }

    func testDockItemsAreIdentifiable() {
        let items = [VEKAIDDockItem(id: 1, title: "Accueil", glyph: .today, identifier: "vekaid.dock.home"),
                     VEKAIDDockItem(id: 2, title: "Travail", glyph: .work, identifier: "vekaid.dock.work")]
        XCTAssertEqual(Set(items.map(\.id)).count, items.count)
        XCTAssertTrue(items.allSatisfy { $0.identifier.hasPrefix("vekaid.dock.") })
    }

    // Historical Web dock (PRs #136, #140, #141): drag rules and geometry.
    func testDockGeometryCentresAndNearestItem() {
        let g = VEKAIDDockGeometry(width: 360, count: 5)
        XCTAssertEqual(g.itemWidth, (360 - 10 - 8) / 5, accuracy: 0.001)
        XCTAssertEqual(g.center(of: 0), 5 + g.itemWidth / 2, accuracy: 0.001)
        XCTAssertEqual(g.center(of: 4), 360 - 5 - g.itemWidth / 2, accuracy: 0.001)
        for index in 0..<5 {
            XCTAssertEqual(g.nearest(to: g.center(of: index)), index)
            XCTAssertEqual(g.nearest(to: g.center(of: index) + g.itemWidth * 0.45), index)
        }
        XCTAssertEqual(g.nearest(to: -100), 0, "beyond the first item still selects it")
        XCTAssertEqual(g.nearest(to: 900), 4, "beyond the last item still selects it")
    }

    func testDockIndicatorIsHeldBetweenFirstAndLastItems() {
        let g = VEKAIDDockGeometry(width: 360, count: 5)
        XCTAssertEqual(g.clamped(0), g.center(of: 0), accuracy: 0.001)
        XCTAssertEqual(g.clamped(360), g.center(of: 4), accuracy: 0.001)
        XCTAssertEqual(g.clamped(180), 180, accuracy: 0.001, "between items the capsule stays under the finger")
    }

    func testDockDragStartsOnlyOnHorizontalTravel() {
        XCTAssertEqual(VEKAIDDockDragRule.decide(CGSize(width: 3, height: 0)), .undecided)
        XCTAssertEqual(VEKAIDDockDragRule.decide(CGSize(width: 5, height: 1)), .drag)
        XCTAssertEqual(VEKAIDDockDragRule.decide(CGSize(width: -6, height: 2)), .drag)
        XCTAssertEqual(VEKAIDDockDragRule.decide(CGSize(width: 2, height: 9)), .abandon, "a vertical swipe is not a drag")
        XCTAssertEqual(VEKAIDDockDragRule.decide(CGSize(width: 4, height: 6)), .undecided)
        XCTAssertEqual(VEKAIDDockDragRule.tapSuppression, 0.35, accuracy: 0.0001)
    }

    func testDockKeepsTheFiveOriginalIcons() {
        XCTAssertEqual(VEKAIDDockGlyph.allCases.map(\.rawValue), ["today", "work", "learn", "intel", "you"])
        let rect = CGRect(x: 0, y: 0, width: 24, height: 24)
        for glyph in VEKAIDDockGlyph.allCases {
            let bounds = VEKAIDDockGlyphShape(glyph: glyph).path(in: rect).boundingRect
            XCTAssertFalse(bounds.isEmpty, glyph.rawValue)
            XCTAssertTrue(rect.insetBy(dx: 2.9, dy: 2.9).contains(bounds), "\(glyph.rawValue) stays in the 24 grid")
        }
    }

    func testCustomDockOpticalBalanceScalesWithoutChangingGlyphBounds() {
        XCTAssertEqual(VEKAIDDockGlyph.today.opticalYOffset(for: 24), -1.25)
        XCTAssertEqual(VEKAIDDockGlyph.learn.opticalYOffset(for: 24), 1.25)
        for size in [CGFloat(16), 22, 24, 30, 44] {
            let frame = CGRect(x: 0, y: 0, width: size, height: size)
            for glyph in VEKAIDDockGlyph.allCases {
                let offset = glyph.opticalYOffset(for: size)
                XCTAssertLessThanOrEqual(abs(offset), size * 0.06)
                if glyph != .today && glyph != .learn { XCTAssertEqual(offset, 0) }
                let strokeRadius = 0.9 * size / 24
                let visible = VEKAIDDockGlyphShape(glyph: glyph).path(in: frame)
                    .boundingRect.insetBy(dx: -strokeRadius, dy: -strokeRadius)
                    .offsetBy(dx: 0, dy: offset)
                XCTAssertTrue(frame.contains(visible), "\(glyph.rawValue) at \(size) pt")
            }
        }
        XCTAssertEqual(VEKAIDDockGlyph.learn.opticalYOffset(for: 30), 1.5625, accuracy: 0.0001)
    }

    func testSectionLabelsAreTrackedOnlyForSeparateLetterScripts() {
        for latin in ["Compétences suivies", "Session quotidienne", "Kurse", "Tiến độ học tập", "Обзор", "CPU · 3"] {
            XCTAssertGreaterThan(VEKAIDSignature.labelTracking(for: latin), 0, latin)
        }
        for joined in ["الجلسة اليومية", "दैनिक सत्र", "每日复习", "毎日の復習", "오늘의 학습"] {
            XCTAssertEqual(VEKAIDSignature.labelTracking(for: joined), 0, joined)
        }
    }

    func testScreenIntrosReuseTranslatedOnboardingCopyInEveryLanguage() {
        let locales = ["fr", "en", "ar", "de", "es", "hi", "id", "it", "ja", "ko", "nl", "pt", "ru", "tr", "vi", "zh-Hans"]
        for locale in locales {
            XCTAssertTrue(NativeOnboarding.hasCompleteCopy(locale), locale)
            for goal in [NativeOnboarding.Goal.skills, .projects, .computer] {
                XCTAssertFalse(NativeOnboarding.title(goal, locale: locale).isEmpty, "\(locale) \(goal)")
            }
        }
        XCTAssertNotEqual(NativeOnboarding.title(.skills, locale: "ar"), NativeOnboarding.title(.skills, locale: "fr"))
    }

    func testInteractionMotionStaysQuickSubtleAndInterruptible() {
        XCTAssertTrue((0.9..<1).contains(VEKAIDMotionTokens.pressScale), "pressed items shrink, but only slightly")
        XCTAssertLessThanOrEqual(VEKAIDMotionTokens.pressResponse, 0.3, "press feedback must feel immediate")
        XCTAssertTrue((0.6..<1).contains(VEKAIDMotionTokens.pressDamping), "springy without oscillating")
        XCTAssertTrue((0.3...0.8).contains(VEKAIDMotionTokens.entranceDuration))
        XCTAssertTrue((0.9..<1).contains(VEKAIDMotionTokens.entranceScale))
    }
}
