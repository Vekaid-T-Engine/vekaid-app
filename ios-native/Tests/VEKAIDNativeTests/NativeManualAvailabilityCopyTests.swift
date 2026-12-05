import Foundation
import XCTest
@testable import VEKAIDNative

final class NativeManualAvailabilityCopyTests: XCTestCase {
    func testEveryLocaleHasExplicitDistinctManualStatusCopy() {
        let locales = Set(NativeShellLocale.supported)
        XCTAssertEqual(NativeManualAvailabilityCopy.supportedLocales, locales)
        let english = NativeShellLocale.resolve("en", systemIdentifier: "en_US")
        let statuses: [NativeManualAvailability.Status] = [.unknown, .available, .cooldown, .unavailable]
        for locale in locales {
            let language = NativeShellLocale.resolve(locale, systemIdentifier: "en_US")
            XCTAssertTrue(NativeManualAvailabilityCopy.isComplete(locale), locale)
            let reports = statuses.map { NativeManualAvailabilityCopy.status($0, language) }
            XCTAssertEqual(Set(reports).count, 4)
            if locale != "en" {
                for key in NativeManualAvailabilityCopy.Key.allCases {
                    XCTAssertNotEqual(NativeManualAvailabilityCopy.text(key, language),
                                      NativeManualAvailabilityCopy.text(key, english), locale)
                }
            }
        }
        let copy = NativeManualAvailabilityCopy.text(.introduction, english)
        XCTAssertTrue(copy.contains("Historical manual reports"))
        XCTAssertTrue(copy.contains("No live quotas checked"))
        XCTAssertTrue(copy.contains("not proof of availability"))
        XCTAssertTrue(NativeManualAvailabilityCopy.text(.reset, english).contains("no zone"))
        let chinese = NativeShellLocale.resolve("zh-Hans", systemIdentifier: "zh_CN")
        XCTAssertTrue(NativeManualAvailabilityCopy.text(.introduction, chinese).contains("未查询实时配额"))
        XCTAssertTrue(NativeManualAvailabilityCopy.text(.reset, chinese).contains("无时区"))
        XCTAssertEqual(NativeManualAvailability.Service.allCases.map(\.title),
                       ["OpenAI Codex", "ChatGPT", "Claude Code", "Claude Chat",
                        "DeepSeek Chat", "DeepSeek API", "Ollama · Qwen3.5"])
    }

    func testHubMinimumPreservesItsBaseHeightAndHonorsLargeTargetPreference() {
        XCTAssertEqual(NativeTouchTargets.minimum(48, enlarged: false), 48)
        XCTAssertEqual(NativeTouchTargets.minimum(48, enlarged: true), 56)
    }
}
