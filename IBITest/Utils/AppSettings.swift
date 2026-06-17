//
//  AppSettings.swift
//  IBITest
//

import SwiftUI
import Combine

enum AppLanguage: String, CaseIterable, Hashable {
    case english = "en"
    case hebrew = "he"

    var displayName: String {
        switch self {
        case .english: return "English"
        case .hebrew: return "עברית"
        }
    }

    var locale: Locale { Locale(identifier: rawValue) }

    var layoutDirection: LayoutDirection {
        self == .hebrew ? .rightToLeft : .leftToRight
    }
}

class AppSettings: ObservableObject {
    @Published var isDarkMode: Bool = false
    @Published var language: AppLanguage = .english
    @Published var biometrics: Bool = false
    
    static let darkModeKey = "com.ibitest.general.darkmode"
    static let languageKey = "com.ibitest.general.language"
    
    private var storage: SimpleStorage
    private var cancellables = Set<AnyCancellable>()

    var colorScheme: ColorScheme { isDarkMode ? .dark : .light }
    
    init(storage: SimpleStorage = UserDefaults.standard) {
        self.storage = storage
        self.isDarkMode = self.storage.getBool(key: Self.darkModeKey)
        if let lang = self.storage.getString(key: Self.languageKey), let language = AppLanguage(rawValue: lang) {
            self.language = language
        }
        setupObservation()
    }
    
    private func setupObservation() {
        // Debounce search so we don't re-query SQLite on every keystroke.
        $isDarkMode
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] val in
                self?.storage.put(key: Self.darkModeKey, data: val)
            }
            .store(in: &cancellables)

        $language
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] val in
                self?.storage.put(key: Self.languageKey, data: val.rawValue)
            }
            .store(in: &cancellables)
    }
}
