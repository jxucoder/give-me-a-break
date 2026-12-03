import XCTest
@testable import Give_Me_A_Break

final class ReminderTypeTests: XCTestCase {
    func testFallbackMessagesAreNeverEmpty() {
        for type in ReminderType.allCases {
            XCTAssertFalse(type.fallbackMessages.isEmpty)
            XCTAssertFalse(type.randomFallbackMessage.isEmpty)
            XCTAssertFalse(type.fallbackMessage(isStanding: false).isEmpty)
            XCTAssertFalse(type.fallbackMessage(isStanding: true).isEmpty)
        }
    }

    func testStandSitMessageDependsOnCurrentPosition() {
        let standing = ReminderType.standSit.fallbackMessage(isStanding: true)
        let sitting = ReminderType.standSit.fallbackMessage(isStanding: false)
        XCTAssertNotEqual(standing, sitting)
        let language = AppLanguage.current
        if language == .english || (language == .automatic && Bundle.main.preferredLocalizations.first == "en") {
            XCTAssertTrue(standing.localizedCaseInsensitiveContains("sit"))
            XCTAssertTrue(sitting.localizedCaseInsensitiveContains("stand"))
        }
    }

    func testAppBundleContainsLocalizedReminderText() throws {
        let source = "Time for a break! Step away and rest your eyes."
        for language in ["de", "es", "fr", "ja", "ko", "ru", "zh-Hans", "zh-Hant"] {
            let path = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj"))
            let bundle = try XCTUnwrap(Bundle(path: path))
            let message = bundle.localizedString(forKey: source, value: "", table: nil)
            XCTAssertNotEqual(message, source, language)
            XCTAssertFalse(message.isEmpty, language)
        }
    }

    func testExplicitLanguageOverridesSystemLocalization() {
        XCTAssertNil(AppLanguage.automatic.localeOverride)
        XCTAssertEqual(AppLanguage.automatic.localized("Take a Break"), String(localized: "Take a Break"))
        XCTAssertEqual(AppLanguage.english.localized("Take a Break"), "Take a Break")
        XCTAssertEqual(AppLanguage.french.localized("Take a Break"), "Faire une pause")
        XCTAssertEqual(AppLanguage.traditionalChinese.localized("Idle after \(5) min"), "未操作 5 分鐘後視為閒置")
    }

    func testSparkleBuildNumberMustOutrankLegacyMarketingVersion() {
        XCTAssertEqual("12".compare("11", options: .numeric), .orderedDescending)
        XCTAssertEqual("11".compare("1.6.3", options: .numeric), .orderedDescending)
        XCTAssertEqual("1.6.4".compare("11", options: .numeric), .orderedAscending)
    }
}
