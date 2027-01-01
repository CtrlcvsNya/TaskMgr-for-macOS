import XCTest
@testable import TaskMgrCore

final class AppLanguageTests: XCTestCase {
    func testSystemSelectsChineseScriptByRegion() {
        for tag in ["zh", "zh-CN", "zh-SG", "zh-Hans", "zh-Hans-JP"] {
            XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: [tag]), .simplifiedChinese)
        }
        for tag in ["zh-TW", "zh-HK", "zh-MO", "zh-Hant", "zh-Hant-US"] {
            XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: [tag]), .traditionalChinese)
        }
    }

    func testExplicitScriptWinsOverRegion() {
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["zh-Hans-HK"]), .simplifiedChinese)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["zh-Hant-CN"]), .traditionalChinese)
    }

    func testSystemFallbackAndManualOverrides() {
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: []), .english)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["en-JP", "zh-Hans"]), .english)
        XCTAssertEqual(AppLanguage.system.resolved(preferredLanguages: ["ja-JP"]), .english)
        for choice in AppLanguage.allCases where choice != .system {
            XCTAssertEqual(choice.resolved(preferredLanguages: ["zh-TW"]), choice)
            XCTAssertEqual(AppLanguage(rawValue: choice.rawValue), choice)
        }
    }
}
