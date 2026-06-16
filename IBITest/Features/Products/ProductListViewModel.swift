//
//  ProductListViewModel.swift
//  IBITest
//

import Foundation
import Combine

@MainActor
class ProductListViewModel: ObservableObject {

    // MARK: - Published outputs

    @Published private(set) var displayedProducts: [any ProductInfo] = []
    @Published var filterOptions = ProductFilterOptions()
    @Published var searchQuery: String = ""
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var errorMessage: String?

    // MARK: - Internal state

    @Published private var allProducts: [any ProductInfo] = []

    private var currentPage = 0
    private var totalItems = 0

    private let pageSize = 10
    private let service: ProductService
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Derived

    var hasMore: Bool { allProducts.count < totalItems }

    var isInSearchMode: Bool {
        !searchQuery.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var availableCategories: [String] {
        Array(Set(allProducts.compactMap(\.itemCategory))).sorted()
    }

    /// True when products are loaded but the current search + filter combination yields nothing.
    var isFilteredEmpty: Bool {
        !allProducts.isEmpty && displayedProducts.isEmpty
    }

    // MARK: - Init

    init(service: ProductService) {
        self.service = service

        Publishers.CombineLatest3($allProducts, $searchQuery, $filterOptions)
            .map { products, query, options in
                var result = products

                // Local search across title, brand, category and description
                let term = query.trimmingCharacters(in: .whitespaces).lowercased()
                if !term.isEmpty {
                    result = result.filter { p in
                        (p.itemTitle?.lowercased().contains(term) ?? false) ||
                        (p.itemBrand?.lowercased().contains(term) ?? false) ||
                        (p.itemCategory?.lowercased().contains(term) ?? false) ||
                        (p.itemDescription?.lowercased().contains(term) ?? false)
                    }
                }

                return ProductListViewModel.applyFiltersAndSort(to: result, options: options)
            }
            .receive(on: DispatchQueue.main)
            .assign(to: &$displayedProducts)
    }

    // MARK: - Load

    func loadProducts() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        currentPage = 0
        do {
            let result: ProductListDTO = try await service.fetchProducts(limit: pageSize, page: 0)
            allProducts = result.products
            totalItems = result.total
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func loadNextPage() async {
        guard !isLoadingMore, hasMore, !isLoading else { return }
        isLoadingMore = true
        let nextPage = currentPage + 1
        do {
            let result: ProductListDTO = try await service.fetchProducts(limit: pageSize, page: nextPage)
            allProducts.append(contentsOf: result.products)
            currentPage = nextPage
            totalItems = result.total
        } catch {}
        isLoadingMore = false
    }

    // MARK: - Filter & Sort

    private static func applyFiltersAndSort(
        to products: [any ProductInfo],
        options: ProductFilterOptions
    ) -> [any ProductInfo] {
        var result = products

        if let cat = options.selectedCategory {
            result = result.filter { $0.itemCategory == cat }
        }
        if options.minRating > 0 {
            result = result.filter { $0.itemRating >= options.minRating }
        }

        switch options.sortOrder {
        case .default:       break
        case .priceLowHigh:  result.sort { $0.itemPrice < $1.itemPrice }
        case .priceHighLow:  result.sort { $0.itemPrice > $1.itemPrice }
        case .ratingHighLow: result.sort { $0.itemRating > $1.itemRating }
        case .ratingLowHigh: result.sort { $0.itemRating < $1.itemRating }
        case .titleAZ:       result.sort { ($0.itemTitle ?? "") < ($1.itemTitle ?? "") }
        case .titleZA:       result.sort { ($0.itemTitle ?? "") > ($1.itemTitle ?? "") }
        }

        return result
    }
}
