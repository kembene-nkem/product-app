//
//  AppSettingsTests.swift
//  IBITestTests
//

import XCTest
import SwiftUI
@testable import IBITest

final class AppSettingsTests: XCTestCase {

    // MARK: - init from storage

    func test_init_loadsDarkMode_fromStorage() {
        let storage = MockSimpleStorage()
        storage.put(key: AppSettings.darkModeKey, data: true)
        let settings = AppSettings(storage: storage)
        XCTAssertTrue(settings.isDarkMode)
    }

    func test_init_defaultsDarkMode_toFalse_whenNotStored() {
        let settings = AppSettings(storage: MockSimpleStorage())
        XCTAssertFalse(settings.isDarkMode)
    }

    func test_init_loadsLanguage_fromStorage() {
        let storage = MockSimpleStorage()
        storage.put(key: AppSettings.languageKey, data: AppLanguage.hebrew.rawValue)
        let settings = AppSettings(storage: storage)
        XCTAssertEqual(settings.language, .hebrew)
    }

    func test_init_defaultsLanguage_toEnglish_whenNotStored() {
        let settings = AppSettings(storage: MockSimpleStorage())
        XCTAssertEqual(settings.language, .english)
    }

    func test_init_ignoresUnknownLanguageKey() {
        let storage = MockSimpleStorage()
        storage.put(key: AppSettings.languageKey, data: "xx")
        let settings = AppSettings(storage: storage)
        XCTAssertEqual(settings.language, .english)
    }

    // MARK: - colorScheme

    func test_colorScheme_isDark_whenDarkModeTrue() {
        let settings = AppSettings(storage: MockSimpleStorage())
        settings.isDarkMode = true
        XCTAssertEqual(settings.colorScheme, .dark)
    }

    func test_colorScheme_isLight_whenDarkModeFalse() {
        let settings = AppSettings(storage: MockSimpleStorage())
        settings.isDarkMode = false
        XCTAssertEqual(settings.colorScheme, .light)
    }

    // MARK: - Combine → storage persistence

    func test_setDarkMode_persistsToStorage() {
        let storage = MockSimpleStorage()
        let settings = AppSettings(storage: storage)
        settings.isDarkMode = true
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        XCTAssertTrue(storage.getBool(key: AppSettings.darkModeKey))
    }

    func test_setDarkMode_false_persistsFalseToStorage() {
        let storage = MockSimpleStorage()
        storage.put(key: AppSettings.darkModeKey, data: true)
        let settings = AppSettings(storage: storage)
        settings.isDarkMode = false
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        XCTAssertFalse(storage.getBool(key: AppSettings.darkModeKey))
    }

    func test_setLanguage_persistsRawValueToStorage() {
        let storage = MockSimpleStorage()
        let settings = AppSettings(storage: storage)
        settings.language = .hebrew
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        XCTAssertEqual(storage.getString(key: AppSettings.languageKey), "he")
    }

    // MARK: - AppLanguage helpers

    func test_appLanguage_locale_english() {
        XCTAssertEqual(AppLanguage.english.locale.identifier, "en")
    }

    func test_appLanguage_locale_hebrew() {
        XCTAssertEqual(AppLanguage.hebrew.locale.identifier, "he")
    }

    func test_appLanguage_layoutDirection_hebrew_isRTL() {
        XCTAssertEqual(AppLanguage.hebrew.layoutDirection, .rightToLeft)
    }

    func test_appLanguage_layoutDirection_english_isLTR() {
        XCTAssertEqual(AppLanguage.english.layoutDirection, .leftToRight)
    }
}
