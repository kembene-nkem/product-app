//
//  Constants.swift
//  IBITest
//
import Foundation

enum AppConstants {
    static let baseURL = "https://dummyjson.com"
    nonisolated static let TOKEN_TIME_TO_LIVE_MINUTES = 10
}

extension String {
    var trimmed: String? {
        let newString = self.trimmingCharacters(in: .whitespacesAndNewlines)
        if newString.isEmpty {
            return nil
        }
        return newString
    }
}
