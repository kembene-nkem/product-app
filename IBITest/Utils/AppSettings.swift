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

    var colorScheme: ColorScheme { isDarkMode ? .dark : .light }
}
