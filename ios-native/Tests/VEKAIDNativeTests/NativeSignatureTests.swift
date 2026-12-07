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
        let items = [VEKAIDDockItem(id: 1, title: "Accueil", systemImage: "house", identifier: "vekaid.dock.home"),
                     VEKAIDDockItem(id: 2, title: "Travail", systemImage: "briefcase", identifier: "vekaid.dock.work")]
        XCTAssertEqual(Set(items.map(\.id)).count, items.count)
        XCTAssertTrue(items.allSatisfy { $0.identifier.hasPrefix("vekaid.dock.") })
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
