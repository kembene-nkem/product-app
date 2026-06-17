//
//  Constants.swift
//  IBITest
//
import Foundation

enum AppConstants {
    static let baseURL = "https://dummyjson.com"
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
