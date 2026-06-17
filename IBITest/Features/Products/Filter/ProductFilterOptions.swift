//
//  ProductFilterOptions.swift
//  IBITest
//

struct ProductFilterOptions: Equatable {
    var sortOrder: ProductSortOrder = .default
    var selectedCategory: String? = nil
    var minRating: Double = 0
    var showFavouritesOnly: Bool = false

    var isActive: Bool { activeCount > 0 }

    var activeCount: Int {
        (sortOrder != .default ? 1 : 0) +
        (selectedCategory != nil ? 1 : 0) +
        (minRating > 0 ? 1 : 0) +
        (showFavouritesOnly ? 1 : 0)
    }

    mutating func reset() { self = .init() }
}
